import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDb {
  static Database? _db;

  static Future<Database> get _database async {
    final existing = _db;
    if (existing != null) return existing;

    final path = p.join(await getDatabasesPath(), 'liveworks.db');
    final db = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE units (
            code TEXT PRIMARY KEY,
            name TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE assessments (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            year INTEGER NOT NULL,
            unit_code TEXT NOT NULL REFERENCES units(code)
          )''');
        await db.execute('''
          CREATE TABLE projects (
            id INTEGER PRIMARY KEY,
            assessment_id INTEGER NOT NULL REFERENCES assessments(id),
            name TEXT NOT NULL,
            status TEXT NOT NULL,
            description TEXT,
            uploaded_by TEXT,
            created_at TEXT
          )''');
        await db.execute('''
          CREATE TABLE archives (
            id INTEGER PRIMARY KEY,
            project_id INTEGER NOT NULL UNIQUE
              REFERENCES projects(id) ON DELETE CASCADE,
            file_name TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE documents (
            id INTEGER PRIMARY KEY,
            project_id INTEGER NOT NULL
              REFERENCES projects(id) ON DELETE CASCADE,
            file_name TEXT NOT NULL,
            type TEXT NOT NULL
          )''');
      },
    );
    _db = db;
    return db;
  }

  static Future<void> replaceAll(List<Map<String, dynamic>> projects) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('documents');
      await txn.delete('archives');
      await txn.delete('projects');
      await txn.delete('assessments');
      await txn.delete('units');

      for (final j in projects) {
        final unit = j['unit'] as Map<String, dynamic>;
        final assessment = j['assessment'] as Map<String, dynamic>;
        final members = (j['members'] as List?) ?? [];
        final archive = j['archive'] as Map<String, dynamic>?;
        final documents = (j['documents'] as List?) ?? [];

        await txn.insert('units', {
          'code': unit['code'],
          'name': unit['name'],
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        await txn.insert('assessments', {
          'id': assessment['id'],
          'name': assessment['name'],
          'year': assessment['year'],
          'unit_code': unit['code'],
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        await txn.insert('projects', {
          'id': j['id'],
          'assessment_id': assessment['id'],
          'name': j['name'],
          'status': j['status'],
          'description': j['description'],
          'uploaded_by': members.isEmpty ? null : members.first['name'],
          'created_at': j['created_at'],
        });
        if (archive != null) {
          await txn.insert('archives', {
            'id': archive['id'],
            'project_id': j['id'],
            'file_name': archive['file_name'],
          });
        }
        for (final d in documents) {
          await txn.insert('documents', {
            'id': d['id'],
            'project_id': j['id'],
            'file_name': d['file_name'],
            'type': d['type'],
          });
        }
      }
    });
  }

  static Future<List<Map<String, dynamic>>> projectList() async {
    final db = await _database;
    return db.rawQuery('''
      SELECT p.id, p.name, p.status, p.description, p.created_at,
             a.unit_code, a.year
      FROM projects p
      JOIN assessments a ON a.id = p.assessment_id
      ORDER BY p.created_at DESC''');
  }

  static Future<Map<String, dynamic>?> projectDetail(int id) async {
    final db = await _database;
    final rows = await db.rawQuery(
      '''
      SELECT p.id, p.name, p.status, p.description, p.created_at,
             p.uploaded_by,
             a.id AS assessment_id, a.name AS assessment_name, a.year,
             u.code AS unit_code, u.name AS unit_name
      FROM projects p
      JOIN assessments a ON a.id = p.assessment_id
      JOIN units u ON u.code = a.unit_code
      WHERE p.id = ?''',
      [id],
    );
    if (rows.isEmpty) return null;
    final r = rows.first;

    final archives = await db.query(
      'archives',
      where: 'project_id = ?',
      whereArgs: [id],
    );
    final docs = await db.query(
      'documents',
      where: 'project_id = ?',
      whereArgs: [id],
    );

    return {
      'id': r['id'],
      'name': r['name'],
      'status': r['status'],
      'description': r['description'],
      'created_at': r['created_at'],
      'unit': {'code': r['unit_code'], 'name': r['unit_name']},
      'assessment': {
        'id': r['assessment_id'],
        'name': r['assessment_name'],
        'year': r['year'],
      },
      'members': [
        {'name': r['uploaded_by']},
      ],
      'archive': archives.isEmpty
          ? null
          : {
              'id': archives.first['id'],
              'file_name': archives.first['file_name'],
            },
      'documents': docs
          .map(
            (d) => {
              'id': d['id'],
              'file_name': d['file_name'],
              'type': d['type'],
            },
          )
          .toList(),
    };
  }

  static Future<void> clear() => replaceAll([]);
}
