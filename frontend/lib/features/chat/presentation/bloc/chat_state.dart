import 'package:frontend/features/chat/domain/entities/chat_message.dart';

abstract class ChatState {}

class ChatInitial extends ChatState {}

class ChatLoaded extends ChatState {
  final List<ChatMessage> messages;
  ChatLoaded({required this.messages});
}

class ChatError extends ChatState {
  final String message;
  ChatError(this.message);
}
