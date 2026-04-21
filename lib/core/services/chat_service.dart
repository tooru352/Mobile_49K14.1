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

  static Future<List<dynamic>> getMessages(String conversationId) async {
    final res =
        await ApiClient.get('/chats/conversations/$conversationId/messages');
    return res['data'] as List;
  }

  static Future<Map<String, dynamic>> sendMessage(
      String conversationId, String content) async {
    final res = await ApiClient.post(
        '/chats/conversations/$conversationId/messages', {'content': content});
    return res['data'];
  }

  static Future<void> recallMessage(String messageId) async {
    await ApiClient.delete('/chats/messages/$messageId');
  }

  static Future<void> editMessage(String messageId, String content) async {
    await ApiClient.patch('/chats/messages/$messageId', {'content': content});
  }
}
