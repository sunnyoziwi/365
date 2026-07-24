import 'package:frontend/features/chat/domain/entities/chat_message.dart';
import 'package:frontend/features/chat/domain/repository/chat_repository.dart';

class LoadChatHistoryUseCase {
  final ChatRepository repository;
  LoadChatHistoryUseCase(this.repository);

  Future<ChatHistoryResult> call(
    String conversationId, {
    int limit = 20,
    int skip = 0,
  }) =>
      repository.loadHistory(conversationId, limit: limit, skip: skip);
}
