import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/config/env.dart';

class GeocodingService {
  static Future<LatLng?> geocode(String destination) async {
    if (destination.isEmpty) return null;
    try {
      final r = await http.get(Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json'
        '?address=${Uri.encodeComponent(destination)}&key=$kGoogleMapsApiKey',
      ));
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        final results = data['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final loc = results[0]['geometry']['location'];
          return LatLng((loc['lat'] as num).toDouble(), (loc['lng'] as num).toDouble());
        }
      }
    } catch (e) {
      debugPrint('Geocode error: $e');
    }
    return null;
  }
}
