import 'dart:convert';
import 'package:frontend/core/contants/api_urls.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/features/trip/data/models/trip_model.dart';
import 'package:frontend/features/place/data/models/place_model.dart';

// Di chuyển từ lib/service/trip_service.dart — chỉ update imports
class TripService {
  static Future<List<Trip>> fetchTrips() async {
    try {
      final r = await http.get(Uri.parse('$kBaseUrl$kTrips'));
      if (r.statusCode == 200) {
        return (jsonDecode(r.body) as List)
            .map((j) => Trip.fromJson(j))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<Trip?> createTrip(Map<String, dynamic> data) async {
    final r = await http.post(
      Uri.parse('$kBaseUrl$kTrips'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    if (r.statusCode == 200) return Trip.fromJson(jsonDecode(r.body));
    return null;
  }

  static Future<TripDetail?> fetchTripDetail(String tripId) async {
    try {
      final r = await http.get(Uri.parse('$kBaseUrl${kTrip(tripId)}'));
      if (r.statusCode == 200) return TripDetail.fromJson(jsonDecode(r.body));
    } catch (_) {}
    return null;
  }

  static Future<void> updateTrip(String tripId, Map<String, dynamic> data) =>
      http.patch(
        Uri.parse('$kBaseUrl${kTrip(tripId)}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

  static Future<void> deleteTrip(String tripId) =>
      http.delete(Uri.parse('$kBaseUrl${kTrip(tripId)}'));

  static Future<void> addPlaceToDay(String tripId, int day, PlaceModel place) =>
      http.post(
        Uri.parse('$kBaseUrl${kTripDayPlaces(tripId, day)}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(place.toJson()),
      );

  static Future<String?> fetchPlacePhoto(String placeId) async {
    if (placeId.isEmpty) return null;
    try {
      final r = await http.get(Uri.parse('$kBaseUrl${kPlacePhoto(placeId)}'));
      if (r.statusCode == 200) {
        final url = jsonDecode(r.body)['photo_url'] as String?;
        return (url != null && url.isNotEmpty) ? url : null;
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> fetchDestinationPhoto(String destination) async {
    if (destination.trim().isEmpty) return null;
    try {
      final r = await http.get(
          Uri.parse('$kBaseUrl${kDestinationPhoto(destination)}'));
      if (r.statusCode == 200) {
        final url = jsonDecode(r.body)['photo_url'] as String?;
        return (url != null && url.isNotEmpty) ? url : null;
      }
    } catch (_) {}
    return null;
  }
}