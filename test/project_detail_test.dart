import 'package:flutter_test/flutter_test.dart';
import 'package:liveworks_mobile_flutter/models/project_detail.dart';

void main() {
  group('ProjectDetail.fromJson', () {
    final fullJson = {
      'id': 1,
      'name': 'RUG629',
      'status': 'active',
      'description': 'Test description',
      'unit': {'code': 'ICTPRG557', 'name': 'Mobile development'},
      'assessment': {'id': 3, 'name': 'Assessment 2', 'year': 2025},
      'members': [
        {'name': 'Brendan', 'role': 'client'},
      ],
      'archive': {'id': 5, 'file_name': 'project.zip'},
      'documents': [
        {'id': 9, 'file_name': 'notes.pdf', 'type': 'pdf'},
        {'id': 10, 'file_name': 'readme.txt', 'type': 'txt'},
      ],
    };

    test('parses the nested unit, assessment, archive and documents', () {
      final detail = ProjectDetail.fromJson(fullJson);

      expect(detail.id, 1);
      expect(detail.name, 'RUG629');
      expect(detail.status, 'active');
      expect(detail.description, 'Test description');
      expect(detail.unitCode, 'ICTPRG557');
      expect(detail.unitName, 'Mobile development');
      expect(detail.assessmentName, 'Assessment 2');
      expect(detail.year, '2025');
      expect(detail.uploadedBy, 'Brendan');
      expect(detail.archive?.fileName, 'project.zip');
      expect(detail.documents.length, 2);
      expect(detail.documents.first.fileName, 'notes.pdf');
    });

    test('handles no archive, no members and no documents', () {
      final detail = ProjectDetail.fromJson({
        ...fullJson,
        'description': null,
        'members': [],
        'archive': null,
        'documents': [],
      });

      expect(detail.description, isNull);
      expect(detail.uploadedBy, isNull);
      expect(detail.archive, isNull);
      expect(detail.documents, isEmpty);
    });

    test('throws when the unit section is missing', () {
      final broken = Map<String, dynamic>.from(fullJson)..remove('unit');

      expect(() => ProjectDetail.fromJson(broken), throwsA(isA<TypeError>()));
    });
  });
}
