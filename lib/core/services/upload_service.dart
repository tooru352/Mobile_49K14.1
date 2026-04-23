import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:http/http.dart' as http;
import 'api_client.dart';

class UploadService {
  /// Upload từ File (mobile/desktop)
  static Future<String?> uploadImage(File file) async {
    try {
      final token = await ApiClient.getToken();
      if (token == null) return null;

      final uri = Uri.parse('${ApiClient.baseUrl}/posts/upload-image');
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath(
          'image',
          file.path,
          filename: file.path.split(Platform.pathSeparator).last,
        ));

      final res = await request.send().timeout(const Duration(seconds: 30));
      final body = await res.stream.bytesToString();
      if (res.statusCode == 200 || res.statusCode == 201) {
        return (jsonDecode(body) as Map<String, dynamic>)['url'] as String?;
      }
      return null;
    } catch (e) {
      debugPrint('UPLOAD error: $e');
      return null;
    }
  }

  /// Upload từ bytes (web hoặc khi không có path)
  static Future<String?> uploadImageBytes(
      List<int> bytes, String filename) async {
    try {
      final token = await ApiClient.getToken();
      if (token == null) return null;

      final uri = Uri.parse('${ApiClient.baseUrl}/posts/upload-image');
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: filename,
        ));

      final res = await request.send().timeout(const Duration(seconds: 30));
      final body = await res.stream.bytesToString();
      if (res.statusCode == 200 || res.statusCode == 201) {
        return (jsonDecode(body) as Map<String, dynamic>)['url'] as String?;
      }
      return null;
    } catch (e) {
      debugPrint('UPLOAD bytes error: $e');
      return null;
    }
  }
}
