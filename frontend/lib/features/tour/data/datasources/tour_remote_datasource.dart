import 'dart:convert';
import 'package:frontend/core/contants/api_urls.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/features/tour/data/models/tour_model.dart';

class TourService {
  static Future<List<TourModel>> fetchTours() async {
    try {
      final r = await http.get(Uri.parse('$kBaseUrl$kTours'));
      if (r.statusCode == 200) {
        return (jsonDecode(r.body) as List)
            .map((j) => TourModel.fromJson(j))
            .toList();
      }
    } catch (_) {}
    return [];
  }
}
