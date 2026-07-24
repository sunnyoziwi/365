import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/features/chat/domain/entities/chat_message.dart';
import 'package:frontend/features/chat/domain/usecase/send_message_usecase.dart';
import 'package:frontend/features/chat/domain/usecase/load_chat_history_usecase.dart';
import 'chat_event.dart';
import 'chat_state.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final SendMessageUseCase sendMessageUseCase;
  final LoadChatHistoryUseCase loadChatHistoryUseCase;

  ChatBloc({
    required this.sendMessageUseCase,
    required this.loadChatHistoryUseCase,
  }) : super(ChatInitial()) {
    on<LoadChatHistoryEvent>((event, emit) async {
      try {
        final result = await loadChatHistoryUseCase.call(event.conversationId);
        emit(ChatLoaded(messages: result.messages));
      } catch (e) {
        emit(ChatError(e.toString()));
      }
    });

    on<SendChatMessageEvent>((event, emit) async {
      final current = state is ChatLoaded
          ? List<ChatMessage>.from((state as ChatLoaded).messages)
          : <ChatMessage>[];
      current.add(ChatMessage(isUser: true, text: event.message));
      final aiMessage = ChatMessage(isUser: false, text: '', isLoading: true);
      current.add(aiMessage);
      emit(ChatLoaded(messages: List.from(current)));

      await emit.forEach<StreamChunk>(
        sendMessageUseCase.call(
          event.message,
          conversationId: event.conversationId,
          tripId: event.tripId,
        ),
        onData: (chunk) {
          if (chunk.type == 'text') {
            aiMessage.text += chunk.data as String;
            aiMessage.isLoading = false;
          } else if (chunk.type == 'format') {
            aiMessage.format = chunk.data as ChatFormat;
            aiMessage.isLoading = false;
          } else if (chunk.type == 'place') {
            try {
              final place = PlaceModel.fromJson(chunk.data as Map<String, dynamic>);
              aiMessage.places = List.from(aiMessage.places)..add(place);
            } catch (_) {}
          }
          return ChatLoaded(messages: List.from(current));
        },
      );
    });
  }
}
