import 'dart:convert';
import 'package:frontend/core/contants/api_urls.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/features/conversation/data/models/conversation_model.dart';

/// Di chuyển từ lib/service/conversation_service.dart
/// Giữ nguyên static methods để không break chat_page
class ConversationService {
  static Future<List<ConversationItem>> fetchAll() async {
    try {
      final r = await http.get(Uri.parse('$kBaseUrl$kConversations'));
      if (r.statusCode == 200) {
        return (jsonDecode(r.body) as List)
            .map((j) => ConversationItem.fromJson(j))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<String?> create() async {
    try {
      final r = await http.post(
        Uri.parse('$kBaseUrl$kConversations'),
        headers: {'Content-Type': 'application/json'},
      );
      if (r.statusCode == 200) {
        return jsonDecode(r.body)['conversation_id'] as String?;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> rename(String id, String title) => http.patch(
        Uri.parse('$kBaseUrl${kConversation(id)}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'title': title}),
      );

  static Future<void> delete(String id) =>
      http.delete(Uri.parse('$kBaseUrl${kConversation(id)}'));

  static Future<void> linkToTrip(String conversationId, String tripId) =>
      http.patch(
        Uri.parse('$kBaseUrl${kConversation(conversationId)}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'trip_id': tripId}),
      );

  static Future<List<ConversationItem>> fetchTripChats(String tripId) async {
    try {
      final r = await http.get(Uri.parse('$kBaseUrl${kTripChats(tripId)}'));
      if (r.statusCode == 200) {
        return (jsonDecode(r.body) as List)
            .map((j) => ConversationItem.fromJson(j))
            .toList();
      }
    } catch (_) {}
    return [];
  }
}