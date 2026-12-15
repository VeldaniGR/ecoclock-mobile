// NDVI sobre un chip Sentinel-2 (ecoclock-chip/1). Port de client/chip_ndvi.py.
// Método ecoclock-ndvi-chip/1: aritmética entera hasta la división final por píxel.
//
// Dependencias: package:crypto (sha256). dart:io (ZLibDecoder) -> solo móvil/escritorio.

import 'dart:convert';
import 'dart:io' show ZLibDecoder;
import 'dart:math' show min;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const chipFormat = 'ecoclock-chip/1';
const chipSize = 256;
const chipTile = 10980;
const chipMaxIndex = chipTile ~/ chipSize - 1; // 41
const chipMethod = 'ecoclock-ndvi-chip/1';

/// La tarea no se puede resolver aquí: NO se envía nada al servidor.
class ChipTaskException implements Exception {
  final String message;
  ChipTaskException(this.message);
  @override
  String toString() => 'ChipTaskException: $message';
}

/// Sink que guarda como máximo [limit] bytes y aborta en cuanto se pasa
/// (equivale al `decompress(data, expected + 1)` de Python).
class _LimitSink extends ByteConversionSinkBase {
  final Uint8List buf;
  int length = 0;
  _LimitSink(int limit) : buf = Uint8List(limit);

  @override
  void add(List<int> chunk) {
    if (length + chunk.length > buf.length) {
      throw ChipTaskException('chip_data descomprime a más de raw_bytes');
    }
    buf.setRange(length, length + chunk.length, chunk);
    length += chunk.length;
  }

  @override
  void close() {}
}

/// Decodifica `chip_data` (zlib+base64) a los bytes exactos del hash.
Uint8List inlineRaw(Map chipData, int nBands) {
  if (chipData['encoding'] != 'zlib+base64') {
    throw ChipTaskException(
        'encoding de chip_data no soportado: ${chipData['encoding']}');
  }
  final expected = nBands * chipSize * chipSize * 2;
  if (chipData['raw_bytes'] != expected) {
    throw ChipTaskException('chip_data con tamaño inesperado');
  }
  final data = chipData['data'];
  if (data is! String) throw ChipTaskException('chip_data sin datos');
  final Uint8List comp;
  try {
    comp = base64Decode(data);
  } on FormatException {
    throw ChipTaskException('chip_data: base64 inválido');
  }
  final sink = _LimitSink(expected);
  try {
    final conv = ZLibDecoder().startChunkedConversion(sink);
    for (var i = 0; i < comp.length; i += 16384) {
      conv.add(Uint8List.sublistView(comp, i, min(i + 16384, comp.length)));
    }
    conv.close();
  } on ChipTaskException {
    rethrow;
  } on FormatException {
    throw ChipTaskException('chip_data corrupto (zlib)');
  }
  if (sink.length != expected) {
    throw ChipTaskException('chip_data corrupto (tamaño tras descomprimir)');
  }
  return sink.buf;
}

void _checkToken(String name, Object? v) {
  if (v is! String || v.isEmpty || RegExp(r'[;,\n\r]').hasMatch(v)) {
    throw ChipTaskException('$name inválido: $v');
  }
}

/// Mismo texto, carácter a carácter, que la cabecera de chiphash.py.
String chipHeader(String scene, int row, int col, List<String> bands) {
  _checkToken('scene_ref', scene);
  if (bands.isEmpty) throw ChipTaskException('sin bandas');
  for (final b in bands) {
    _checkToken('banda', b);
  }
  if (row < 0 || row > chipMaxIndex || col < 0 || col > chipMaxIndex) {
    throw ChipTaskException('chip fuera de la tesela o de borde: ($row, $col)');
  }
  return '$chipFormat;scene=$scene;row=$row;col=$col;size=$chipSize;'
      'bands=${bands.join(',')};dtype=u2le\n';
}

/// Python: round() redondea mitades al par; Dart .round() las aleja de cero.
int roundHalfEven(double x) {
  final f = x.floorToDouble();
  final d = x - f;
  final fi = f.toInt();
  if (d < 0.5) return fi;
  if (d > 0.5) return fi + 1;
  return fi.isEven ? fi : fi + 1;
}

/// offset en DN enteros. Si el servidor envía `offset_dn`, se usa tal cual.
int offsetDn(Map rad) {
  final o = rad['offset_dn'];
  if (o is int) return o;
  if (o is num && o == o.roundToDouble()) return o.toInt();
  final scale = (rad['scale'] as num?)?.toDouble() ?? 0.0001;
  final offset = (rad['offset'] as num?)?.toDouble() ?? -0.1;
  return roundHalfEven(offset / scale);
}

int _asIndex(Object? v, String name) {
  if (v is int) return v;
  throw ChipTaskException('$name inválido: $v');
}

/// Calcula el NDVI medio del chip. Síncrona y pura: lanza [ChipTaskException]
/// si algo no cuadra (en ese caso la tarea NO debe enviarse).
Map<String, dynamic> computeChipNdvi(Map<String, dynamic> payload) {
  final sw = Stopwatch()..start();
  final chip = (payload['chip'] as Map?) ?? {};
  if (chip['format'] != chipFormat) {
    throw ChipTaskException('formato de chip no soportado: ${chip['format']}');
  }
  final bands = [for (final b in (chip['bands'] as List? ?? [])) '$b'];
  final iR = bands.indexOf('B04');
  final iN = bands.indexOf('B08');
  if (iR < 0 || iN < 0) throw ChipTaskException('el chip no incluye B04 y B08');

  final chipData = payload['chip_data'];
  if (chipData is! Map) {
    // La APK no lee COG.
    throw ChipTaskException('la tarea no trae chip_data: no se puede calcular');
  }
  final row = _asIndex(chip['row'], 'row');
  final col = _asIndex(chip['col'], 'col');
  final scene = chip['scene_ref'];
  _checkToken('scene_ref', scene);

  final raw = inlineRaw(chipData, bands.length);

  // Hash = SHA-256(cabecera + bytes de las bandas); los bytes de chip_data SON los del hash.
  final bb = BytesBuilder(copy: false)
    ..add(utf8.encode(chipHeader(scene as String, row, col, bands)))
    ..add(raw);
  final hash = sha256.convert(bb.takeBytes()).toString();
  if (hash != payload['input_hash']) {
    throw ChipTaskException(
        'los píxeles no coinciden con input_hash: no se calcula');
  }

  final offDn = offsetDn((payload['radiometry'] as Map?) ?? {});
  final bd = ByteData.sublistView(raw);
  const nPix = chipSize * chipSize;
  final offR = iR * nPix * 2;
  final offN = iN * nPix * 2;

  var nValid = 0;
  var sum = 0.0;
  for (var i = 0; i < nPix; i++) {
    final r = bd.getUint16(offR + 2 * i, Endian.little);
    final n = bd.getUint16(offN + 2 * i, Endian.little);
    if (r == 0 || n == 0) continue;
    final den = n + r + 2 * offDn;
    if (den <= 0) continue;
    final px = (n - r) / den;
    sum += px < -1.0 ? -1.0 : (px > 1.0 ? 1.0 : px);
    nValid++;
  }
  if (nValid == 0) throw ChipTaskException('el chip no tiene píxeles válidos');

  final ndvi = sum / nValid;
  return {
    'type': 'ndvi',
    'version': 2,
    'unit_id': payload['unit_id'] ?? 'unknown',
    'ndvi': double.parse(ndvi.toStringAsFixed(4)),
    'n_valid': nValid, // int: el validador rechaza floats y bool
    'n_total': nPix,
    'input_hash': hash,
    'method': chipMethod,
    'simulated': false,
    'processed_at': DateTime.now().toUtc().toIso8601String(),
    'compute_time_sec':
        double.parse((sw.elapsedMilliseconds / 1000).toStringAsFixed(3)),
    'client': {'device': 'flutter_mobile'},
  };
}
