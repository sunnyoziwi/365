import 'package:frontend/core/data/models/place_model.dart';

enum ChatFormat { grid, row }

class ChatMessage {
  final String id;
  final bool   isUser;
  String       text;
  List<PlaceModel> places;
  ChatFormat   format;
  bool         isLoading;

  ChatMessage({
    required this.isUser,
    String?  id,
    this.text      = '',
    this.places    = const [],
    this.format    = ChatFormat.grid,
    this.isLoading = false,
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();
}

class StreamChunk {
  final String  type; // "text" | "place" | "format" | "meta" | "done" | "error"
  final dynamic data;
  const StreamChunk(this.type, this.data);
}

class ChatHistoryResult {
  final List<ChatMessage> messages;
  final int total;
  final bool hasMore;
  final String? tripId;

  ChatHistoryResult({
    required this.messages,
    required this.total,
    required this.hasMore,
    this.tripId,
  });
}
