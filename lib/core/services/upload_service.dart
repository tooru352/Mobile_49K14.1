import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'api_client.dart';

class UploadService {
  static Future<String?> uploadImage(File file) async {
    try {
      final token = await ApiClient.getToken();
      if (token == null) {
        debugPrint('UPLOAD: no token');
        return null;
      }

      final uri = Uri.parse('${ApiClient.baseUrl}/posts/upload-image');
      debugPrint('UPLOAD to: $uri');
      debugPrint('UPLOAD file: ${file.path} (${await file.length()} bytes)');

      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(
          await http.MultipartFile.fromPath(
            'image',
            file.path,
            filename: file.path.split(Platform.pathSeparator).last,
          ),
        );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final body = await streamedResponse.stream.bytesToString();
      debugPrint('UPLOAD response ${streamedResponse.statusCode}: $body');

      if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 201) {
        final data = jsonDecode(body) as Map<String, dynamic>;
        final url = data['url'] as String?;
        debugPrint('UPLOAD success: $url');
        return url;
      }
      debugPrint('UPLOAD failed with status ${streamedResponse.statusCode}');
      return null;
    } catch (e, stack) {
      debugPrint('UPLOAD error: $e');
      debugPrint('UPLOAD stack: $stack');
      return null;
    }
  }
}
