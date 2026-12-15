// flutter test test/chip_ndvi_test.dart
// Vectores: scripts/gen_chip_vectors.py --out test/fixtures/chip_ndvi_vectors.json
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:ecoclock_mobile/services/chip_ndvi.dart'; // ajusta la ruta/nombre del paquete

void main() {
  final fixture = jsonDecode(
          File('test/fixtures/chip_ndvi_vectors.json').readAsStringSync())
      as Map<String, dynamic>;
  final cases = (fixture['cases'] as List).cast<Map<String, dynamic>>();

  group('computeChipNdvi: vectores de Python', () {
    for (final c in cases.where((c) => c['expect_error'] != true)) {
      test(c['name'] as String, () {
        final exp = c['expected'] as Map<String, dynamic>;
        final out = computeChipNdvi(
            Map<String, dynamic>.from(c['payload'] as Map));

        // Contrato de validate_output._validate_ndvi / _check_chip_input
        expect(out['type'], 'ndvi');
        expect(out['version'], 2);
        expect(out['n_valid'], isA<int>());
        expect(out['n_valid'], inInclusiveRange(1, 65536));
        expect(out['ndvi'], isA<double>());
        expect((out['ndvi'] as double).isFinite, isTrue);
        expect(out['ndvi'], inInclusiveRange(-1.0, 1.0));
        expect(out['simulated'], false);
        expect(out['method'], exp['method']);
        expect(out['input_hash'], exp['input_hash']);

        expect(out['n_valid'], exp['n_valid']);
        expect(out['n_total'], exp['n_total']);
        // COMPARE usa tolerancia absoluta 0.002; aquí exigimos mucho más
        // (4.º decimal puede bailar 1 unidad por el orden de suma).
        expect(out['ndvi'] as double, closeTo(exp['ndvi'] as num, 1.1e-4));
        // serializable tal cual
        expect(() => jsonEncode(out), returnsNormally);
      });
    }
  });

  group('computeChipNdvi: casos que deben fallar sin enviar', () {
    for (final c in cases.where((c) => c['expect_error'] == true)) {
      test(c['name'] as String, () {
        expect(
            () => computeChipNdvi(
                Map<String, dynamic>.from(c['payload'] as Map)),
            throwsA(isA<ChipTaskException>()));
      });
    }
  });

  group('offset en DN', () {
    test('offset_dn explícito manda', () {
      expect(offsetDn({'offset_dn': -1000, 'scale': 0.0001, 'offset': -0.05}),
          -1000);
      expect(offsetDn({'offset_dn': -1000.0}), -1000);
    });
    test('sin offset_dn: offset/scale', () {
      expect(offsetDn({'scale': 0.0001, 'offset': -0.1}), -1000);
      expect(offsetDn({'scale': 0.0001, 'offset': -0.05}), -500);
      expect(offsetDn({}), -1000); // valores por defecto de Python
    });
    test('mitades al par, como round() de Python', () {
      expect(roundHalfEven(2.5), 2);
      expect(roundHalfEven(3.5), 4);
      expect(roundHalfEven(-2.5), -2);
      expect(roundHalfEven(-3.5), -4);
      expect(roundHalfEven(-1000.0), -1000);
    });
  });

  test('cabecera idéntica a la de chiphash.py', () {
    expect(
        chipHeader('S2B_X_T31TDG_2026', 7, 11, ['B04', 'B08']),
        'ecoclock-chip/1;scene=S2B_X_T31TDG_2026;row=7;col=11;size=256;'
        'bands=B04,B08;dtype=u2le\n');
  });
}
