import 'package:frontend/features/chat/domain/entities/chat_message.dart';
import 'package:frontend/features/chat/domain/repository/chat_repository.dart';
import '../datasources/chat_service.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatService remoteDataSource;

  ChatRepositoryImpl(this.remoteDataSource);

  @override
  Stream<StreamChunk> sendMessage(
    String message, {
    String? conversationId,
    String? tripId,
  }) =>
      remoteDataSource.sendMessage(
        message,
        conversationId: conversationId,
        tripId: tripId,
      );

  @override
  Future<ChatHistoryResult> loadHistory(
    String conversationId, {
    int limit = 20,
    int skip = 0,
  }) async {
    final raw = await remoteDataSource.loadHistory(
      conversationId,
      limit: limit,
      skip: skip,
    );
    final rawMessages = raw['messages'] as List? ?? [];
    return ChatHistoryResult(
      messages: remoteDataSource.parseMessages(rawMessages),
      total: raw['total'] as int? ?? 0,
      hasMore: raw['has_more'] as bool? ?? false,
      tripId: raw['trip_id'] as String?,
    );
  }
}
