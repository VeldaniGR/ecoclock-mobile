import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;
import 'dart:math' show min;

import 'package:http/http.dart' as http;

import 'chip_ndvi.dart'; // NDVI por chip (ecoclock-ndvi-chip/1)

// ---------------------------------------------------------------------------
// Configuración GBIF (equivalente a client/biodiversity.py)
// ---------------------------------------------------------------------------
const _gbifHost = 'api.gbif.org';
const _timeout = Duration(seconds: 30);
const _realMethodDefault = 'gbif_occurrence_count';
const _fallbackMethod = 'placeholder_fallback'; // NUNCA cuenta como medición real

/// true  = si falla la red/GBIF, la excepción sube al llamador y la tarea NO se
///         envía (el móvil no gasta tareas sin cobertura).
/// false = igual que Python: cae a placeholder_fallback ante cualquier error.
const _failOnNetworkError = true;

final _taxonCache = <String, int>{};

class _ValueError implements Exception {
  final String message;
  _ValueError(this.message);
}

// ---------------------------------------------------------------------------
// Punto único de entrada. OJO: ahora es async -> los llamadores deben usar await.
// ---------------------------------------------------------------------------
Future<Map<String, dynamic>> computeTaskOutput(
    Map<String, dynamic> payload) async {
  final type = (payload['type'] as String? ?? 'ndvi').toLowerCase();
  final now = DateTime.now().toUtc().toIso8601String();

  if (type == 'posidonia') {
    final unitId = payload['unit_id'] ?? 'unknown';
    final value = 500.0 + (DateTime.now().millisecond % 24500);
    return {
      'type': 'posidonia',
      'version': 1,
      'unit_id': unitId,
      'metric': 'surface_m2',
      'value': value,
      'unit': 'm2',
      'method': 'placeholder',
      'processed_at': now,
      'client': {'device': 'flutter_mobile'},
    };
  }

  if (type == 'biodiversity') {
    return _computeBiodiversity(payload);
  }

  // NDVI por chip (payload v2): cálculo real sobre `chip_data`. Si falta chip_data o
  // algo no cuadra lanza ChipTaskException y la tarea NO se envía (la APK no lee COG).
  if (type == 'ndvi' && payload['chip'] != null) {
    return computeChipNdvi(payload);
  }

  // NDVI (default)
  final bands = (payload['bands'] as Map?) ?? {};
  final red = (bands['red'] as num?)?.toDouble();
  final nir = (bands['nir'] as num?)?.toDouble();
  late final double ndvi;
  late final String method;
  if (red != null && nir != null) {
    final denom = (nir + red) == 0 ? 1e-9 : (nir + red);
    ndvi = ((nir - red) / denom).clamp(-1.0, 1.0);
    method = 'formula_bands';
  } else {
    ndvi = 0.1 + (DateTime.now().millisecond % 80) / 100.0;
    method = 'placeholder';
  }
  return {
    'type': 'ndvi',
    'version': 1,
    'ndvi': double.parse(ndvi.toStringAsFixed(4)),
    'method': method,
    'processed_at': now,
    'client': {'device': 'flutter_mobile'},
  };
}

// ---------------------------------------------------------------------------
// Biodiversidad (port de client/biodiversity.py)
// ---------------------------------------------------------------------------
int _asInt(dynamic v, int def) =>
    v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? def : def);

Future<Map<String, dynamic>> _getJson(Uri uri) async {
  final r = await http.get(uri).timeout(_timeout);
  if (r.statusCode != 200) {
    throw http.ClientException('GBIF HTTP ${r.statusCode}', uri);
  }
  return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
}

Future<int> _resolveTaxonKey(String name) async {
  final cached = _taxonCache[name];
  if (cached != null) return cached;
  final data = await _getJson(
      Uri.https(_gbifHost, '/v1/species/match', {'name': name}));
  final key = data['usageKey'];
  final mt = data['matchType'];
  final conf = (data['confidence'] as num?) ?? 100;
  final ok = (mt == 'EXACT' || mt == 'FUZZY') && conf >= 90;
  if (key == null || !ok) {
    throw _ValueError("taxon no resuelto de forma fiable en GBIF: '$name'");
  }
  final k = (key as num).toInt();
  _taxonCache[name] = k;
  return k;
}

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc ^= b;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

Future<Map<String, dynamic>> _computeBiodiversity(
    Map<String, dynamic> payload) async {
  final sw = Stopwatch()..start();
  final unitId = payload['unit_id'] ?? 'unknown';
  final bbox = payload['bbox'];
  final params = (payload['params'] as Map?) ?? {};
  final source = (payload['source'] as Map?) ?? {};

  final metric = (params['metric'] as String?) ?? 'species_richness';
  final limit = min(_asInt(params['limit'], 300), 300);
  final maxRecords = _asInt(params['max_records'], 3000);
  final yearFrom = source['year_from'] ?? 2015;
  final yearTo = source['year_to'] ?? 2024;
  final taxon = payload['taxon'] as String?;

  // Mejora para móvil: si no hace falta la riqueza de especies, basta el
  // recuento total de la primera respuesta (limit=0) -> 1 sola petición.
  final needsSpecies = metric == 'species_richness';

  final species = <String>{};
  var fetched = 0;
  int? gbifTotal;
  var simulated = false;
  String? error;
  late int value;
  late int totalOcc;
  late String method;

  try {
    if (bbox is! Map) {
      throw _ValueError('payload sin bbox: no se puede consultar GBIF');
    }
    final taxonKey = (taxon != null && taxon.isNotEmpty)
        ? await _resolveTaxonKey(taxon)
        : null;

    var offset = 0;
    while (fetched < maxRecords) {
      final q = <String, String>{
        'decimalLongitude': '${bbox['min_lon']},${bbox['max_lon']}',
        'decimalLatitude': '${bbox['min_lat']},${bbox['max_lat']}',
        'hasCoordinate': 'true',
        'hasGeospatialIssue': 'false',
        'year': '$yearFrom,$yearTo',
        'limit': '${needsSpecies ? limit : 0}',
        'offset': '$offset',
      };
      if (taxonKey != null) q['taxonKey'] = '$taxonKey';
      final country = source['country'];
      if (country != null && '$country'.isNotEmpty) q['country'] = '$country';

      final data =
          await _getJson(Uri.https(_gbifHost, '/v1/occurrence/search', q));
      gbifTotal ??= (data['count'] as num?)?.toInt();
      if (!needsSpecies) break;

      final results = (data['results'] as List?) ?? [];
      if (results.isEmpty) break;
      for (final rec in results) {
        final name = (rec['species'] ?? rec['scientificName']) as String?;
        if (name != null && name.trim().isNotEmpty) species.add(name.trim());
        fetched++;
      }
      if (data['endOfRecords'] == true || results.length < limit) break;
      offset += limit;
    }

    totalOcc = gbifTotal ?? fetched;
    value = needsSpecies ? species.length : totalOcc;
    method = (params['method'] as String?) ?? _realMethodDefault;
  } catch (e) {
    if (_failOnNetworkError &&
        (e is SocketException ||
            e is TimeoutException ||
            e is http.ClientException)) {
      rethrow;
    }
    simulated = true;
    final name = e is _ValueError ? 'ValueError' : e.runtimeType.toString();
    final msg = e is _ValueError ? e.message : e.toString();
    final full = '$name: $msg';
    error = full.substring(0, min(200, full.length));
    value = 120 + (_crc32(utf8.encode('$unitId')) % 400);
    totalOcc = value * 4;
    method = _fallbackMethod;
  }

  final out = <String, dynamic>{
    'type': 'biodiversity',
    'version': 1,
    'unit_id': unitId,
    'taxon': taxon,
    'metric': metric,
    'value': value,
    'unit': metric.contains('richness') ? 'species' : 'occurrences',
    'occurrence_count': totalOcc,
    'species_count': species.length,
    'records_fetched': fetched,
    'truncated': !simulated && fetched >= maxRecords,
    'method': method,
    'simulated': simulated,
    'processed_at': DateTime.now().toUtc().toIso8601String(),
    'compute_time_sec':
        double.parse((sw.elapsedMilliseconds / 1000).toStringAsFixed(2)),
    'client': {'device': 'flutter_mobile'},
  };
  if (error != null) out['error'] = error;
  return out;
}
