import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

/// Centralized HTTP client managing JWT headers, JSON parsing, and multipart uploads.
class ApiClient {
  final String baseUrl;
  final http.Client _client;
  String? _token;

  ApiClient({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = baseUrl ?? AppConstants.apiBaseUrl,
        _client = client ?? http.Client();

  String? get token => _token;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  Future<void> loadToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(AppConstants.prefAuthToken);
    } catch (_) {
      // Safe fallback in headless tests
    }
  }

  Future<void> setToken(String? token) async {
    _token = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (token == null || token.isEmpty) {
        await prefs.remove(AppConstants.prefAuthToken);
      } else {
        await prefs.setString(AppConstants.prefAuthToken, token);
      }
    } catch (_) {
      // Safe fallback
    }
  }

  Map<String, String> _headers({bool json = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (json) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? queryParams]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');
    if (queryParams == null || queryParams.isEmpty) return uri;
    final filtered = <String, String>{};
    queryParams.forEach((key, value) {
      if (value.isNotEmpty) {
        filtered[key] = value;
      }
    });
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<dynamic> get(String path, {Map<String, String>? queryParams}) async {
    try {
      final response = await _client.get(_uri(path, queryParams), headers: _headers());
      return _decodeResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Unable to reach backend server: $e');
    }
  }

  Future<dynamic> post(String path, {Object? body, Map<String, String>? queryParams}) async {
    try {
      final response = await _client.post(
        _uri(path, queryParams),
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      );
      return _decodeResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Unable to reach backend server: $e');
    }
  }

  Future<dynamic> put(String path, {Object? body}) async {
    try {
      final response = await _client.put(
        _uri(path),
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      );
      return _decodeResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Unable to reach backend server: $e');
    }
  }

  Future<dynamic> patch(String path, {Object? body}) async {
    try {
      final response = await _client.patch(
        _uri(path),
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      );
      return _decodeResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Unable to reach backend server: $e');
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final response = await _client.delete(_uri(path), headers: _headers());
      return _decodeResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Unable to reach backend server: $e');
    }
  }

  Future<Uint8List> getBytes(String path, {Map<String, String>? queryParams}) async {
    try {
      final response = await _client.get(_uri(path, queryParams), headers: _headers(json: false));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _decodeResponse(response);
      }
      return response.bodyBytes;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Unable to download report: $e');
    }
  }

  Future<dynamic> uploadMultipart(
    String path, {
    String method = 'POST',
    required Uint8List bytes,
    required String filename,
    String? mimeType,
    Map<String, String>? fields,
  }) async {
    try {
      final request = http.MultipartRequest(method, _uri(path));
      request.headers.addAll(_headers(json: false));
      if (fields != null) {
        request.fields.addAll(fields);
      }
      final mediaType = _resolveMediaType(filename, mimeType);
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
        contentType: mediaType,
      ));
      final streamed = await _client.send(request);
      final response = await http.Response.fromStream(streamed);
      return _decodeResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'File upload failed: $e');
    }
  }

  MediaType _resolveMediaType(String filename, String? mimeType) {
    if (mimeType != null && mimeType.contains('/')) {
      final parts = mimeType.split('/');
      return MediaType(parts[0], parts[1]);
    }
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return MediaType('image', 'jpeg');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.gif')) return MediaType('image', 'gif');
    if (lower.endsWith('.pdf')) return MediaType('application', 'pdf');
    if (lower.endsWith('.doc')) return MediaType('application', 'msword');
    if (lower.endsWith('.docx')) {
      return MediaType('application', 'vnd.openxmlformats-officedocument.wordprocessingml.document');
    }
    if (lower.endsWith('.csv')) return MediaType('text', 'csv');
    if (lower.endsWith('.txt')) return MediaType('text', 'plain');
    return MediaType('application', 'octet-stream');
  }

  dynamic _decodeResponse(http.Response response) {
    Map<String, dynamic>? payload;
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        }
      } catch (_) {
        // Non-JSON error body
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (payload != null && payload.containsKey('data')) {
        return payload['data'];
      }
      return payload;
    }

    final message = payload?['message']?.toString() ??
        payload?['error']?.toString() ??
        'Request failed with status ${response.statusCode}';
    throw ApiException(response.statusCode, message);
  }
}
