import 'package:flutter_test/flutter_test.dart';
import 'package:liveworks_mobile_flutter/models/assessment.dart';

void main() {
  group('Assessment.fromJson', () {
    test('reads id, name and a numeric year as text', () {
      final assessment = Assessment.fromJson({
        'id': 3,
        'name': 'Assessment 2',
        'year': 2025,
      });

      expect(assessment.id, 3);
      expect(assessment.name, 'Assessment 2');
      expect(assessment.year, '2025');
    });

    test('accepts a year that is already text', () {
      final assessment = Assessment.fromJson({
        'id': 3,
        'name': 'Assessment 2',
        'year': '2025',
      });

      expect(assessment.year, '2025');
    });

    test('throws when the name is missing', () {
      expect(
        () => Assessment.fromJson({'id': 3, 'year': 2025}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
