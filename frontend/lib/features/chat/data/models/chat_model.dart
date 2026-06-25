import 'package:frontend/features/place/data/models/place_model.dart';

// Di chuyển từ lib/model/chat_model.dart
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