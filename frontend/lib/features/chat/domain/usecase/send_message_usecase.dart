import 'package:frontend/features/chat/domain/entities/chat_message.dart';
import 'package:frontend/features/chat/domain/repository/chat_repository.dart';

class SendMessageUseCase {
  final ChatRepository repository;
  SendMessageUseCase(this.repository);

  Stream<StreamChunk> call(
    String message, {
    String? conversationId,
    String? tripId,
  }) =>
      repository.sendMessage(
        message,
        conversationId: conversationId,
        tripId: tripId,
      );
}
