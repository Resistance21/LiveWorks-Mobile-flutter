import 'package:flutter_test/flutter_test.dart';
import 'package:liveworks_mobile_flutter/models/unit.dart';

void main() {
  group('Unit.fromJson', () {
    test('reads id, unit code and unit name', () {
      final unit = Unit.fromJson({
        'id': 1,
        'unit_code': 'ICTPRG557',
        'unit_name': 'Mobile development',
      });

      expect(unit.id, 1);
      expect(unit.unitCode, 'ICTPRG557');
      expect(unit.unitName, 'Mobile development');
    });

    test('throws when the unit code is missing', () {
      expect(
        () => Unit.fromJson({'id': 1, 'unit_name': 'Mobile development'}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
