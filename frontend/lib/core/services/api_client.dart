import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:oms_frontend/core/constants/app_constants.dart';

/// Exception thrown when an OMS backend API request fails.
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, String>? fieldErrors;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.fieldErrors,
  });

  @override
  String toString() => message;
}

/// Centralized HTTP client for communicating with the OMS Spring Boot backend.
class ApiClient {
  final String baseUrl;
  final http.Client _client;
  String? _token;

  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
  })  : baseUrl = baseUrl ?? AppConstants.apiBaseUrl,
        _client = httpClient ?? http.Client();

  String? get token => _token;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  void setToken(String? token) {
    _token = (token != null && token.trim().isNotEmpty) ? token.trim() : null;
  }

  Uri _buildUri(String path, [Map<String, dynamic>? queryParams]) {
    final normalizedBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$normalizedBase$normalizedPath');
    if (queryParams == null || queryParams.isEmpty) return uri;

    final filtered = <String, String>{};
    queryParams.forEach((key, value) {
      if (value != null && '$value'.isNotEmpty) {
        filtered[key] = '$value';
      }
    });
    return uri.replace(queryParameters: filtered);
  }

  Map<String, String> _headers({bool jsonBody = true}) {
    final map = <String, String>{
      'Accept': 'application/json',
    };
    if (jsonBody) {
      map['Content-Type'] = 'application/json';
    }
    if (_token != null && _token!.isNotEmpty) {
      map['Authorization'] = 'Bearer $_token';
    }
    return map;
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? queryParams}) async {
    final response = await _send(() => _client.get(
          _buildUri(path, queryParams),
          headers: _headers(jsonBody: false),
        ));
    return _decodeEnvelope(response);
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParams,
  }) async {
    final response = await _send(() => _client.post(
          _buildUri(path, queryParams),
          headers: _headers(),
          body: body == null ? null : jsonEncode(body),
        ));
    return _decodeEnvelope(response);
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParams,
  }) async {
    final response = await _send(() => _client.put(
          _buildUri(path, queryParams),
          headers: _headers(),
          body: body == null ? null : jsonEncode(body),
        ));
    return _decodeEnvelope(response);
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParams,
  }) async {
    final response = await _send(() => _client.patch(
          _buildUri(path, queryParams),
          headers: _headers(),
          body: body == null ? null : jsonEncode(body),
        ));
    return _decodeEnvelope(response);
  }

  Future<dynamic> delete(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    final response = await _send(() => _client.delete(
          _buildUri(path, queryParams),
          headers: _headers(jsonBody: false),
        ));
    return _decodeEnvelope(response);
  }

  Future<dynamic> multipart(
    String method,
    String path, {
    required String fieldName,
    required List<int> bytes,
    required String filename,
    String? contentType,
    Map<String, dynamic>? queryParams,
  }) async {
    final request = http.MultipartRequest(method, _buildUri(path, queryParams));
    request.headers.addAll(_headers(jsonBody: false));

    MediaType? mediaType;
    if (contentType != null && contentType.contains('/')) {
      final parts = contentType.split('/');
      mediaType = MediaType(parts[0], parts[1]);
    }

    request.files.add(http.MultipartFile.fromBytes(
      fieldName,
      bytes,
      filename: filename,
      contentType: mediaType,
    ));

    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      return _decodeEnvelope(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Unable to reach OMS server ($baseUrl): $e',
      );
    }
  }

  Future<String> getText(String path, {Map<String, dynamic>? queryParams}) async {
    final response = await _send(() => _client.get(
          _buildUri(path, queryParams),
          headers: {
            if (_token != null && _token!.isNotEmpty)
              'Authorization': 'Bearer $_token',
          },
        ));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _decodeEnvelope(response);
    }
    return response.body;
  }

  Future<List<int>> getBytes(String path,
      {Map<String, dynamic>? queryParams}) async {
    final response = await _send(() => _client.get(
          _buildUri(path, queryParams),
          headers: {
            if (_token != null && _token!.isNotEmpty)
              'Authorization': 'Bearer $_token',
          },
        ));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _decodeEnvelope(response);
    }
    return response.bodyBytes;
  }

  Future<List<int>> postBytes(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParams,
  }) async {
    final response = await _send(() => _client.post(
          _buildUri(path, queryParams),
          headers: {
            'Content-Type': 'application/json',
            if (_token != null && _token!.isNotEmpty)
              'Authorization': 'Bearer $_token',
          },
          body: body == null ? null : jsonEncode(body),
        ));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _decodeEnvelope(response);
    }
    return response.bodyBytes;
  }

  Future<http.Response> _send(Future<http.Response> Function() fn) async {
    try {
      return await fn().timeout(const Duration(seconds: 25));
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Cannot connect to OMS backend at $baseUrl. Ensure the server is running.',
      );
    }
  }

  dynamic _decodeEnvelope(http.Response response) {
    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        // Non-JSON response body
      }
    }

    final okStatus = response.statusCode >= 200 && response.statusCode < 300;
    if (okStatus) {
      if (decoded != null && decoded.containsKey('success')) {
        if (decoded['success'] == true) {
          return decoded['data'];
        }
        throw ApiException(
          statusCode: response.statusCode,
          message: decoded['message']?.toString() ?? 'Request failed.',
          fieldErrors: _parseFieldErrors(decoded['fieldErrors']),
        );
      }
      return decoded ?? response.body;
    }

    final message = decoded?['message']?.toString() ??
        decoded?['error']?.toString() ??
        'Request failed with status ${response.statusCode}';
    throw ApiException(
      statusCode: response.statusCode,
      message: message,
      fieldErrors: _parseFieldErrors(decoded?['fieldErrors']),
    );
  }

  Map<String, String>? _parseFieldErrors(dynamic raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry('$k', '$v'));
    }
    return null;
  }
}
