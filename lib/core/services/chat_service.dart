import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'api_client.dart';

class ChatService {
  static Future<List<dynamic>> getConversations() async {
    final res = await ApiClient.get('/chats/conversations');
    return res['data'] as List;
  }

  static Future<Map<String, dynamic>> createConversation(
      List<String> participantIds,
      {bool isGroup = false,
      String? groupName}) async {
    final res = await ApiClient.post('/chats/conversations', {
      'participantIds': participantIds,
      'isGroup': isGroup,
      if (groupName != null) 'groupName': groupName,
    });
    return res['data'];
  }

  static Future<void> deleteConversation(String conversationId) async {
    await ApiClient.delete('/chats/conversations/$conversationId');
  }

  static Future<List<dynamic>> getMessages(String conversationId) async {
    final res = await ApiClient.get('/chats/conversations/$conversationId/messages');
    return res['data'] as List;
  }

  static Future<Map<String, dynamic>> sendMessage(
      String conversationId, String content,
      {String type = 'text', Map<String, dynamic>? postData}) async {
    final res = await ApiClient.post(
        '/chats/conversations/$conversationId/messages', {
      'content': content,
      'type': type,
      if (postData != null) 'postData': postData,
    });
    return res['data'];
  }

  // Upload file/ảnh vào cuộc trò chuyện
  static Future<Map<String, dynamic>> sendFile(
      String conversationId, File file) async {
    try {
      final token = await ApiClient.getToken();
      final uri = Uri.parse(
          '${ApiClient.baseUrl}/chats/conversations/$conversationId/messages/file');
      
      debugPrint('📤 Uploading file to: $uri');
      debugPrint('📁 File path: ${file.path}');
      
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath(
          'file', file.path,
          filename: file.path.split(Platform.pathSeparator).last,
        ));
      
      debugPrint('🚀 Sending request...');
      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      
      debugPrint('📥 Response status: ${streamed.statusCode}');
      debugPrint('📥 Response body: $body');
      
      if (streamed.statusCode == 200 || streamed.statusCode == 201) {
        final data = jsonDecode(body) as Map<String, dynamic>;
        return data['data'] as Map<String, dynamic>;
      }
      
      debugPrint('❌ Upload failed with status ${streamed.statusCode}');
      throw Exception('Upload file thất bại: ${streamed.statusCode} - $body');
    } catch (e) {
      debugPrint('❌ Upload error: $e');
      rethrow;
    }
  }

  static Future<void> recallMessage(String messageId) async {
    await ApiClient.delete('/chats/messages/$messageId');
  }

  static Future<void> deleteForMe(String messageId) async {
    await ApiClient.post('/chats/messages/$messageId/delete-for-me', {});
  }

  static Future<void> editMessage(String messageId, String content) async {
    await ApiClient.patch('/chats/messages/$messageId', {'content': content});
  }

  static Future<void> markAsRead(String conversationId) async {
    await ApiClient.post('/chats/conversations/$conversationId/mark-read', {});
  }
}
