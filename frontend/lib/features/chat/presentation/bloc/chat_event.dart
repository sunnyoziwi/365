abstract class ChatEvent {}

class LoadChatHistoryEvent extends ChatEvent {
  final String conversationId;
  LoadChatHistoryEvent(this.conversationId);
}

class SendChatMessageEvent extends ChatEvent {
  final String message;
  final String? conversationId;
  final String? tripId;
  SendChatMessageEvent(this.message, {this.conversationId, this.tripId});
}
