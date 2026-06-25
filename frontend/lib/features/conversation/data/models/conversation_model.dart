// Di chuyển từ lib/model/conversation_model.dart
class ConversationItem {
  final String conversationId;
  String title;
  String? tripId;

  ConversationItem({
    required this.conversationId,
    required this.title,
    this.tripId,
  });

  factory ConversationItem.fromJson(Map<String, dynamic> j) => ConversationItem(
        conversationId: j['conversation_id'] as String? ?? '',
        title:          j['title']           as String? ?? 'New Chat',
        tripId:         j['trip_id']         as String?,
      );
}