import 'package:frontend/features/chat/domain/entities/chat_message.dart';

abstract class ChatRepository {
  Stream<StreamChunk> sendMessage(
    String message, {
    String? conversationId,
    String? tripId,
  });

  Future<ChatHistoryResult> loadHistory(
    String conversationId, {
    int limit = 20,
    int skip = 0,
  });
}
