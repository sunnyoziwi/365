import 'dart:convert';
import 'package:frontend/core/contants/api_urls.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/data/models/place_model.dart';

class PlacesService {
  static Future<List<PlaceModel>> search(String query) async {
    if (query.trim().isEmpty) return [];
    try {
      final r = await http.post(
        Uri.parse('$kBaseUrl$kPlacesSearch'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'query': query}),
      );
      if (r.statusCode == 200) {
        return (jsonDecode(r.body) as List)
            .map((j) => PlaceModel.fromJson(j))
            .toList();
      }
    } catch (_) {}
    return [];
  }
}
