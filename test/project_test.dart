import 'package:flutter_test/flutter_test.dart';
import 'package:liveworks_mobile_flutter/models/project.dart';

void main() {
  group('Project.fromJson', () {
    test('project from the API list response converts to Json', () {
      final json = {
        'id': 1,
        'name': 'RUG629',
        'status': 'active',
        'description': 'Test description',
        'unit_code': 'ABC123',
        'year': 2025,
        'created_at': '2025-11-01T00:00:00.000000Z',
      };

      final project = Project.fromJson(json);

      expect(project.id, 1);
      expect(project.name, 'RUG629');
    });

    test('accepts a project with no description', () {
      final json = {
        'id': 2,
        'name': 'No description',
        'status': 'active',
        'description': null,
        'unit_code': 'ABC123',
        'year': 2025,
        'created_at': '2025-11-01T00:00:00.000000Z',
      };

      expect(Project.fromJson(json).description, isNull);
    });
  });
}
