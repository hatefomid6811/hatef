import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../services/api_client.dart';

class SchoolStory {
  SchoolStory(Map<String, dynamic> row)
      : id = row['id'] as String,
        author = row['author'] as String,
        expiresAt = DateTime.parse(row['expires_at'] as String),
        seen = row['seen'] == true,
        hasMusic = row['has_music'] == true,
        canDelete = row['can_delete'] == true;

  final String id, author;
  final DateTime expiresAt;
  final bool seen, hasMusic, canDelete;
  bool get active => expiresAt.isAfter(DateTime.now());
}

class SchoolStorySession {
  SchoolStorySession._(this.tenant, this._token, this._baseUrl);

  static const _collection = '/api/v1/school-stories/';
  final String tenant, _token, _baseUrl;

  static Future<SchoolStorySession?> open() async {
    await ApiClient.init();
    final token = ApiClient.token;
    if (token == null || token.isEmpty) return null;
    return SchoolStorySession._(ApiClient.tenantId, token, ApiClient.baseUrl);
  }

  bool get current => tenant == ApiClient.tenantId &&
      _token == ApiClient.token && _baseUrl == ApiClient.baseUrl;

  Future<http.Response> _send(http.BaseRequest request) async {
    if (!current) throw const SchoolStoryException(403);
    final client = http.Client();
    request.followRedirects = false;
    request.headers.addAll({'Authorization': 'Bearer $_token', 'X-Tenant-ID': tenant});
    try {
      final response = await client.send(request).then(http.Response.fromStream)
          .timeout(ApiClient.requestTimeout);
      if (!current) throw const SchoolStoryException(403);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SchoolStoryException(response.statusCode);
      }
      return response;
    } finally {
      client.close();
    }
  }

  Uri _uri([String suffix = '']) => Uri.parse('$_baseUrl$_collection$suffix');

  Future<Map<String, dynamic>> list() async {
    final response = await _send(http.Request('GET', _uri()));
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<Uint8List> media(String id, String part) async =>
      (await _send(http.Request('GET', _uri('$id/media/$part/')))).bodyBytes;

  Future<void> seen(String id) async {
    await _send(http.Request('POST', _uri('$id/seen/')));
  }

  Future<void> delete(String id) async {
    await _send(http.Request('DELETE', _uri('$id/')));
  }

  Future<void> publish(XFile photo, Uint8List bytes, String? track) async {
    final request = http.MultipartRequest('POST', _uri());
    if (track != null) request.fields['track'] = track;
    request.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: photo.name));
    await _send(request);
  }
}

class SchoolStoryException implements Exception {
  const SchoolStoryException(this.status);
  final int status;
}
