import 'package:flutter_test/flutter_test.dart';
import 'package:liveworks_mobile_flutter/models/document_file.dart';

void main() {
  group('DocumentFile.fromJson', () {
    test('reads id and file name', () {
      final doc = DocumentFile.fromJson({'id': 9, 'file_name': 'notes.pdf'});

      expect(doc.id, 9);
      expect(doc.fileName, 'notes.pdf');
    });

    test('throws when the file name is missing', () {
      expect(() => DocumentFile.fromJson({'id': 9}), throwsA(isA<TypeError>()));
    });
  });
}
