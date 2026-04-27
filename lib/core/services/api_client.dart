import 'dart:convert';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform, debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  // ── Base URL ─────────────────────────────────────────────────────────────────
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:3000/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Genymotion: dùng IP thực của máy (không phải 10.0.2.2)
      return 'http://192.168.1.57:3000/api';
    }
    return 'http://localhost:3000/api';
  }

  static const String _tokenKey = 'auth_token';

  // ── Token (persistent) ───────────────────────────────────────────────────────
  static String? _cachedToken;

  static Future<void> saveToken(String token) async {
    _cachedToken = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
    } catch (_) {}
  }

  static Future<String?> getToken() async {
    if (_cachedToken != null) return _cachedToken;
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedToken = prefs.getString(_tokenKey);
    } catch (_) {}
    return _cachedToken;
  }

  static Future<void> clearToken() async {
    _cachedToken = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    } catch (_) {}
  }

  /// Chuyển relative path thành full URL để hiển thị ảnh
  static String resolveUrl(String path) {
    if (path.startsWith('http')) return path;
    final serverRoot = baseUrl.replaceAll('/api', '');
    return '$serverRoot$path';
  }

  static Future<bool> get hasToken async {
    final t = await getToken();
    return t != null;
  }

  // ── Headers ──────────────────────────────────────────────────────────────────
  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ── HTTP methods ──────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> get(String path) async {
    final res = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
    );
    return _handle(res);
  }

  static Future<Map<String, dynamic>> post(
      String path, Map<String, dynamic> body) async {
    final headers = await _headers();
    debugPrint('POST $baseUrl$path');
    debugPrint('Headers: $headers');
    debugPrint('Body: ${jsonEncode(body)}');
    final res = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: headers,
      body: jsonEncode(body),
    );
    return _handle(res);
  }

  static Future<Map<String, dynamic>> patch(
      String path, Map<String, dynamic> body) async {
    final res = await http.patch(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    return _handle(res);
  }

  static Future<Map<String, dynamic>> delete(String path) async {
    final res = await http.delete(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
    );
    return _handle(res);
  }

  /// Upload multipart form (dùng cho comment/post có ảnh)
  static Future<Map<String, dynamic>> multipartPost(
    String path, {
    Map<String, String> fields = const {},
    String? filePath,
    String fileField = 'image',
  }) async {
    final token = await getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.fields.addAll(fields);
    if (filePath != null) {
      request.files.add(await http.MultipartFile.fromPath(fileField, filePath));
    }
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return _handle(res);
  }

  // ── Response handler ──────────────────────────────────────────────────────────
  static Map<String, dynamic> _handle(http.Response res) {
    final bodyStr = utf8.decode(res.bodyBytes).trim();

    debugPrint('HTTP ${res.statusCode} - body: "${bodyStr.substring(0, bodyStr.length.clamp(0, 200))}"');

    if (bodyStr.isEmpty) {
      if (res.statusCode == 401) {
        throw ApiException('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.', 401);
      }
      throw ApiException('Server không phản hồi (${res.statusCode}).', res.statusCode);
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(bodyStr);
    } catch (_) {
      throw ApiException('Phản hồi không hợp lệ từ server.', res.statusCode);
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }

    throw ApiException(
      body['message'] ?? 'Lỗi ${res.statusCode}',
      res.statusCode,
    );
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}
