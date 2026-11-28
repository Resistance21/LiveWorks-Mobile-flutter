import 'package:flutter_test/flutter_test.dart';
import 'package:liveworks_mobile_flutter/models/archive_file.dart';

void main() {
  group('ArchiveFile.fromJson', () {
    test('reads id and file name', () {
      final archive = ArchiveFile.fromJson({
        'id': 5,
        'file_name': 'project.zip',
      });

      expect(archive.id, 5);
      expect(archive.fileName, 'project.zip');
    });

    test('throws when the file name is missing', () {
      expect(() => ArchiveFile.fromJson({'id': 5}), throwsA(isA<TypeError>()));
    });
  });
}
