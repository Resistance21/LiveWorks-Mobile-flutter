import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:liveworks_mobile_flutter/services/local_db.dart';
import 'package:liveworks_mobile_flutter/models/project.dart';
import 'package:file_picker/file_picker.dart';
import 'package:liveworks_mobile_flutter/models/unit.dart';
import 'package:liveworks_mobile_flutter/models/assessment.dart';
import 'package:liveworks_mobile_flutter/models/project_detail.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'dart:typed_data';
import 'dart:async';
import 'dart:io';

class ApiService {
  bool isOffline = false;
  static const List<String> _candidates = [
    'http://10.0.2.2:8000/api', // Android emulator
    'http://127.0.0.1:8000/api', // phone over USB with adb reverse
  ];
  String baseUrl = _candidates.first;

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const String _tokenKey = 'auth_token';

  String? token;
  final http.Client _client = http.Client();

  void dispose() {
    _client.close();
  }

  Map<String, String> get _authHeaders => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  Future<void> detectServer() async {
    for (final url in _candidates) {
      try {
        final response = await _client
            .get(Uri.parse('$url/ping'))
            .timeout(const Duration(seconds: 2));
        if (response.statusCode == 200) {
          baseUrl = url;
          return;
        }
      } catch (_) {
        // This address didn't answer, try the next one.
      }
    }
  }

  Future<String> login(String email, String password) async {
    final uri = Uri.parse('$baseUrl/login');

    final response = await _client
        .post(
          uri,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      token = data['token'] as String;
      await _saveToken(token!);
      return data['role'] as String;
    }

    if (response.statusCode == 422) {
      throw Exception('Invalid email or password');
    }

    throw Exception('Server error (${response.statusCode})');
  }

  Future<void> _saveToken(String value) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<bool> restoreSession() async {
    final saved = await _storage.read(key: _tokenKey);
    if (saved == null) return false;

    token = saved;

    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/user'), headers: _authHeaders)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 401) {
        await _storage.delete(key: _tokenKey);
        token = null;
        return false;
      }
      return true;
    } on SocketException {
      return true;
    } on TimeoutException {
      return true;
    } on http.ClientException {
      return true;
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: _tokenKey);
    token = null;
    await LocalDb.clear();
  }

  Future<List<Project>> fetchProjects() async {
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/projects'), headers: _authHeaders)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 401) {
        throw Exception('Session expired, please log in again');
      }
      if (response.statusCode != 200) {
        throw Exception('Server error (${response.statusCode})');
      }

      final list = jsonDecode(response.body) as List<dynamic>;

      final toSave = <Map<String, dynamic>>[];
      for (final item in list) {
        final summary = item as Map<String, dynamic>;
        final detailResponse = await _client
            .get(
              Uri.parse('$baseUrl/projects/${summary['id']}'),
              headers: _authHeaders,
            )
            .timeout(const Duration(seconds: 10));

        if (detailResponse.statusCode == 200) {
          final detail =
              jsonDecode(detailResponse.body) as Map<String, dynamic>;
          toSave.add({...summary, ...detail});
        }
      }

      await LocalDb.replaceAll(toSave);

      isOffline = false;
      return list
          .map((item) => Project.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      final noConnection =
          e is SocketException ||
          e is TimeoutException ||
          e is http.ClientException;
      if (!noConnection) rethrow;

      isOffline = true;
      final rows = await LocalDb.projectList();
      return rows.map((row) => Project.fromJson(row)).toList();
    }
  }

  Future<List<Unit>> fetchUnits() async {
    final response = await _client
        .get(Uri.parse('$baseUrl/units'), headers: _authHeaders)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Server error (${response.statusCode})');
    }
    final list = jsonDecode(response.body) as List<dynamic>;
    return list.map((e) => Unit.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Assessment>> fetchAssessments(int unitId) async {
    final response = await _client
        .get(
          Uri.parse('$baseUrl/units/$unitId/assessments'),
          headers: _authHeaders,
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Server error (${response.statusCode})');
    }
    final list = jsonDecode(response.body) as List<dynamic>;
    return list
        .map((e) => Assessment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> uploadProject({
    required int assessmentId,
    required String description,
    required PlatformFile zip,
    required List<PlatformFile> documents,
  }) async {
    final request =
        http.MultipartRequest('POST', Uri.parse('$baseUrl/projects'))
          ..headers.addAll(_authHeaders)
          ..fields['assessment_id'] = assessmentId.toString();

    if (description.isNotEmpty) {
      request.fields['project_description'] = description;
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'project',
        await zip.readAsBytes(),
        filename: zip.name,
      ),
    );
    for (final doc in documents) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'documentation[]',
          await doc.readAsBytes(),
          filename: doc.name,
        ),
      );
    }

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 201) return;

    if (response.statusCode == 422) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Upload rejected');
    }

    throw Exception('Server error (${response.statusCode})');
  }

  Future<ProjectDetail> fetchProject(int id) async {
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/projects/$id'), headers: _authHeaders)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        isOffline = false;
        return ProjectDetail.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
      }
      if (response.statusCode == 404) {
        throw Exception('Project not found');
      }
      throw Exception('Server error (${response.statusCode})');
    } catch (e) {
      final noConnection =
          e is SocketException ||
          e is TimeoutException ||
          e is http.ClientException;
      if (!noConnection) rethrow;

      final saved = await LocalDb.projectDetail(id);
      if (saved == null) {
        throw Exception('This project is not saved for offline use');
      }
      isOffline = true;
      return ProjectDetail.fromJson(saved);
    }
  }

  Future<Uint8List> downloadArchive(int archiveId) =>
      _download('archives/$archiveId/download');

  Future<Uint8List> downloadDocument(int documentId) =>
      _download('documents/$documentId/download');

  Future<Uint8List> _download(String path) async {
    final response = await _client
        .get(Uri.parse('$baseUrl/$path'), headers: _authHeaders)
        .timeout(const Duration(seconds: 60));

    if (response.statusCode == 200) return response.bodyBytes;
    if (response.statusCode == 404) {
      throw Exception('File not found on the server');
    }
    throw Exception('Server error (${response.statusCode})');
  }
}
