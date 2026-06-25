import 'dart:convert';
import 'package:frontend/core/contants/api_urls.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/features/chat/data/models/chat_model.dart';
import 'package:frontend/features/place/data/models/place_model.dart';

// Di chuyển từ lib/service/chat_service.dart — chỉ update imports
class ChatService {
  Stream<StreamChunk> sendMessage(
    String message, {
    String? conversationId,
    String? tripId,
  }) async* {
    final req = http.Request('POST', Uri.parse('$kBaseUrl$kChatStream'))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({
        'message': message,
        if (conversationId != null) 'conversation_id': conversationId,
        if (tripId != null) 'trip_id': tripId,
      });

    final client = http.Client();
    try {
      final resp = await client.send(req);
      if (resp.statusCode != 200) {
        yield StreamChunk('error', 'HTTP ${resp.statusCode}');
        return;
      }

      String buf = '';
      String evtType = 'message';

      await for (final chunk in resp.stream.transform(utf8.decoder)) {
        buf += chunk;
        int idx;
        while ((idx = buf.indexOf('\n\n')) != -1) {
          final block = buf.substring(0, idx);
          buf = buf.substring(idx + 2);
          String data = '';
          for (final line in block.split('\n')) {
            if (line.startsWith('event: ')) evtType = line.substring(7).trim();
            if (line.startsWith('data: '))  data    = line.substring(6).trim();
          }
          if (data.isEmpty) continue;
          try {
            final decoded = jsonDecode(data);
            switch (evtType) {
              case 'format':
                final f = (decoded['format'] as String? ?? 'GRID').toUpperCase();
                yield StreamChunk(
                    'format', f == 'ROW' ? ChatFormat.row : ChatFormat.grid);
              case 'text':
                if (decoded['text'] != null)
                  yield StreamChunk('text', decoded['text'] as String);
              case 'place':
                yield StreamChunk('place', decoded);
              case 'meta':
                yield StreamChunk('meta', decoded);
              case 'done':
                yield StreamChunk('done', null);
              case 'error':
                yield StreamChunk(
                    'error', decoded['text'] ?? 'Unknown error');
            }
          } catch (_) {}
        }
      }
    } catch (e) {
      yield StreamChunk('error', e.toString());
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> loadHistory(
    String conversationId, {
    int limit = 20,
    int skip  = 0,
  }) async {
    final r = await http.get(Uri.parse(
      '$kBaseUrl${kConversation(conversationId)}?limit=$limit&skip=$skip',
    ));
    if (r.statusCode == 200) return jsonDecode(r.body) as Map<String, dynamic>;
    return {'messages': [], 'total': 0, 'has_more': false};
  }

  List<ChatMessage> parseMessages(List<dynamic> raw) {
    final List<ChatMessage> out = [];
    for (final m in raw) {
      final role    = m['role']    as String? ?? 'user';
      final content = m['content'] as String? ?? '';
      if (content.isEmpty) continue;
      final msg = ChatMessage(
        isUser: role == 'user',
        text:   content,
        format: (m['format'] as String?) == 'ROW'
            ? ChatFormat.row
            : ChatFormat.grid,
      );
      final placesRaw = m['places'] as List?;
      if (placesRaw != null) {
        msg.places = placesRaw
            .map((p) => PlaceModel.fromJson(p as Map<String, dynamic>))
            .toList();
      }
      out.add(msg);
    }
    return out;
  }
}