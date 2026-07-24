import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/config/env.dart';

class DirectionsService {
  /// Lấy tuyến đường đi bộ qua các điểm [waypoints] (điểm đầu, các điểm
  /// giữa, điểm cuối), trả về danh sách toạ độ đã decode từ polyline.
  static Future<List<LatLng>> fetchWalkingRoute(List<LatLng> waypoints) async {
    if (waypoints.length < 2) return [];
    try {
      final origin = '${waypoints.first.latitude},${waypoints.first.longitude}';
      final dest = '${waypoints.last.latitude},${waypoints.last.longitude}';
      final mid = waypoints.length > 2
          ? '&waypoints=${waypoints.sublist(1, waypoints.length - 1).map((p) => '${p.latitude},${p.longitude}').join('|')}'
          : '';
      final url = 'https://maps.googleapis.com/maps/api/directions/json'
          '?origin=$origin&destination=$dest$mid&mode=walking&key=$kGoogleMapsApiKey';
      final r = await http.get(Uri.parse(url));
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        final routes = data['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          return _decodePolyline(routes[0]['overview_polyline']['points'] as String);
        }
      }
    } catch (e) {
      debugPrint('Directions route error: $e');
    }
    return [];
  }

  static List<LatLng> _decodePolyline(String encoded) {
    final pts = <LatLng>[];
    int i = 0, lat = 0, lng = 0;
    while (i < encoded.length) {
      int r = 0, s = 0, b;
      do {
        b = encoded.codeUnitAt(i++) - 63;
        r |= (b & 0x1F) << s;
        s += 5;
      } while (b >= 0x20);
      lat += (r & 1) != 0 ? ~(r >> 1) : r >> 1;
      r = 0; s = 0;
      do {
        b = encoded.codeUnitAt(i++) - 63;
        r |= (b & 0x1F) << s;
        s += 5;
      } while (b >= 0x20);
      lng += (r & 1) != 0 ? ~(r >> 1) : r >> 1;
      pts.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return pts;
  }
}
