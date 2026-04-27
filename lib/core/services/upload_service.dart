import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:http/http.dart' as http;
import 'api_client.dart';

class UploadService {
  /// Upload ảnh/video bài viết từ File (mobile/desktop) → lưu vào fourpoint/posts
  static Future<String?> uploadImage(File file) async {
    return _upload(file.path, null, null, '/posts/upload-image');
  }

  /// Upload ảnh/video bài viết từ bytes (web) → lưu vào fourpoint/posts
  static Future<String?> uploadImageBytes(List<int> bytes, String filename) async {
    return _uploadBytes(bytes, filename, '/posts/upload-image');
  }

  /// Upload avatar từ File (mobile/desktop) → lưu vào fourpoint/avatars
  static Future<String?> uploadAvatar(File file) async {
    return _upload(file.path, null, null, '/users/upload-avatar');
  }

  /// Upload avatar từ bytes (web) → lưu vào fourpoint/avatars
  static Future<String?> uploadAvatarBytes(List<int> bytes, String filename) async {
    return _uploadBytes(bytes, filename, '/users/upload-avatar');
  }

  // ── Internal helpers ──────────────────────────────────────────────────────

  static Future<String?> _upload(
      String filePath, List<int>? bytes, String? filename, String endpoint) async {
    try {
      final token = await ApiClient.getToken();
      if (token == null) return null;

      final uri = Uri.parse('${ApiClient.baseUrl}$endpoint');
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath(
          'image',
          filePath,
          filename: filePath.split(Platform.pathSeparator).last,
        ));

      final res = await request.send().timeout(const Duration(seconds: 120)); // Tăng timeout cho video
      final body = await res.stream.bytesToString();
      if (res.statusCode == 200 || res.statusCode == 201) {
        return (jsonDecode(body) as Map<String, dynamic>)['url'] as String?;
      }
      debugPrint('UPLOAD error ${res.statusCode}: $body');
      return null;
    } catch (e) {
      debugPrint('UPLOAD error: $e');
      return null;
    }
  }

  static Future<String?> _uploadBytes(
      List<int> bytes, String filename, String endpoint) async {
    try {
      final token = await ApiClient.getToken();
      if (token == null) return null;

      final uri = Uri.parse('${ApiClient.baseUrl}$endpoint');
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(http.MultipartFile.fromBytes('image', bytes, filename: filename));

      final res = await request.send().timeout(const Duration(seconds: 120)); // Tăng timeout cho video
      final body = await res.stream.bytesToString();
      if (res.statusCode == 200 || res.statusCode == 201) {
        return (jsonDecode(body) as Map<String, dynamic>)['url'] as String?;
      }
      debugPrint('UPLOAD bytes error ${res.statusCode}: $body');
      return null;
    } catch (e) {
      debugPrint('UPLOAD bytes error: $e');
      return null;
    }
  }
}
