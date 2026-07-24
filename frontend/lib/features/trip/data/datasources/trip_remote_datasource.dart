import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:frontend/core/contants/api_urls.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/features/trip/data/models/trip_model.dart';
import 'package:frontend/features/trip/domain/entities/trip.dart';
import 'package:frontend/core/data/models/place_model.dart';

// Di chuyển từ lib/service/trip_service.dart — chỉ update imports
class TripService {
  static Future<List<Trip>> fetchTrips() async {
    try {
      final r = await http.get(Uri.parse('$kBaseUrl$kTrips'));
      if (r.statusCode == 200) {
        return (jsonDecode(r.body) as List)
            .map((j) => TripModel.fromJson(j))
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
    if (r.statusCode == 200) return TripModel.fromJson(jsonDecode(r.body));
    return null;
  }

  static Future<TripDetail?> fetchTripDetail(String tripId) async {
    try {
      final r = await http.get(Uri.parse('$kBaseUrl${kTrip(tripId)}'));
      if (r.statusCode == 200) return TripDetailModel.fromJson(jsonDecode(r.body));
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

  static Future<void> renameTrip(String tripId, String title) => http.patch(
        Uri.parse('$kBaseUrl${kTrip(tripId)}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'title': title}),
      );

  static Future<List<PlaceSuggestion>> fetchAutocomplete(String q) async {
    if (q.trim().length < 2) return [];
    try {
      final r = await http.get(
        Uri.parse('$kBaseUrl$kPlacesAutocomplete?q=${Uri.encodeComponent(q)}'),
      );
      if (r.statusCode == 200) {
        return (jsonDecode(r.body) as List)
            .map((j) => PlaceSuggestion.fromJson(j))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// Upload ảnh trip từ máy, trả về URL (base64 data URL tạm thời)
  /// Sau này có thể đổi sang upload lên cloud storage
  static Future<String?> pickAndUploadImage(String tripId) async {
    final input = html.FileUploadInputElement()..accept = 'image/*';
    input.click();

    // Race giữa onChange (chọn file) và window focus (cancel)
    // Dùng completer để resolve khi 1 trong 2 xảy ra
    final picked = await Future.any([
      input.onChange.first.then((_) => true),
      // Khi user cancel, window nhận lại focus sau ~300ms
      html.window.onFocus.first.then((_) async {
        await Future.delayed(const Duration(milliseconds: 300));
        return false;
      }),
    ]);

    if (!picked) return null; // user bấm cancel

    final file = input.files?.first;
    if (file == null) return null;

    // Đọc file thành base64
    final reader = html.FileReader();
    reader.readAsDataUrl(file);
    await reader.onLoad.first;
    final dataUrl = reader.result as String;

    await updateTrip(tripId, {'image_url': dataUrl});
    return dataUrl;
  }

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