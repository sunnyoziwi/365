import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/map/presentation/utils/map_style.dart';
import 'package:frontend/features/itinerary/domain/entities/itinerary_day.dart';
import 'package:frontend/features/map/domain/entities/map_item.dart';
import 'package:frontend/features/map/presentation/utils/marker_generator.dart';

const String _kMapsKey = 'AIzaSyBBfIajnMMISVqJX3CHnf622VW6hLpHe0Q';

class ItineraryMapView extends StatefulWidget {
  final List<ItineraryDayRoute> dayRoutes;

  const ItineraryMapView({super.key, required this.dayRoutes});

  @override
  State<ItineraryMapView> createState() => _ItineraryMapViewState();
}

class _ItineraryMapViewState extends State<ItineraryMapView> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _buildMarkersAndRoutes();
  }

  @override
  void didUpdateWidget(ItineraryMapView old) {
    super.didUpdateWidget(old);
    if (old.dayRoutes != widget.dayRoutes) _buildMarkersAndRoutes();
  }

  String _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('restaurant') || c.contains('food') || c.contains('vietnamese')) return '🍽';
    if (c.contains('cafe') || c.contains('coffee')) return '☕';
    if (c.contains('bar') || c.contains('drink')) return '🍸';
    if (c.contains('hotel') || c.contains('lodging') || c.contains('resort')) return '🏨';
    if (c.contains('museum') || c.contains('gallery')) return '🏛';
    if (c.contains('park') || c.contains('garden')) return '🌿';
    if (c.contains('temple') || c.contains('pagoda')) return '⛩';
    if (c.contains('beach')) return '🏖';
    return '📍';
  }

  String _priceTag(String category) {
    final c = category.toLowerCase();
    if (c.contains('hotel') || c.contains('resort') || c.contains('restaurant')) return '\$\$';
    return '\$';
  }

  Future<void> _buildMarkersAndRoutes() async {
    final markers = <Marker>{};
    final polylines = <Polyline>{};

    for (int i = 0; i < widget.dayRoutes.length; i++) {
      final day = widget.dayRoutes[i];
      final color = AppTheme.dayRouteColors[i % AppTheme.dayRouteColors.length];
      final valid = day.places.where((p) => p.lat != 0.0 || p.lng != 0.0).toList();

      // Markers
      for (final place in valid) {
        final item = MapItem(
          id: '${place.id}_d$i',
          lat: place.lat,
          lng: place.lng,
          title: place.name,
          categoryIcon: _categoryIcon(place.category),
          priceTag: _priceTag(place.category),
        );
        final icon = await MarkerGenerator.createCustomMarker(item, isSelected: false);
        markers.add(Marker(
          markerId: MarkerId('${place.id}_d$i'),
          position: LatLng(place.lat, place.lng),
          icon: icon,
          anchor: const Offset(0.5, 1.0),
        ));
      }

      // Route polyline
      if (valid.length >= 2) {
        final points = await _fetchRoute(valid);
        if (points.isNotEmpty) {
          polylines.add(Polyline(
            polylineId: PolylineId('route_$i'),
            points: points,
            color: color,
            width: 4,
          ));
        } else {
          // fallback: straight lines
          polylines.add(Polyline(
            polylineId: PolylineId('route_${i}_fb'),
            points: valid.map((p) => LatLng(p.lat, p.lng)).toList(),
            color: color,
            width: 3,
            patterns: [PatternItem.dash(12), PatternItem.gap(6)],
          ));
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _markers = markers;
      _polylines = polylines;
    });
    _fitBounds();
  }

  Future<List<LatLng>> _fetchRoute(List<ItineraryPlace> places) async {
    try {
      final origin = '${places.first.lat},${places.first.lng}';
      final dest = '${places.last.lat},${places.last.lng}';
      final mid = places.length > 2
          ? '&waypoints=${places.sublist(1, places.length - 1).map((p) => '${p.lat},${p.lng}').join('|')}'
          : '';
      final url =
          'https://maps.googleapis.com/maps/api/directions/json?origin=$origin&destination=$dest$mid&mode=walking&key=$_kMapsKey';
      final r = await http.get(Uri.parse(url));
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        final routes = data['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          return _decodePolyline(routes[0]['overview_polyline']['points'] as String);
        }
      }
    } catch (e) {
      debugPrint('ItineraryMap route error: $e');
    }
    return [];
  }

  List<LatLng> _decodePolyline(String encoded) {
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

  void _fitBounds() {
    if (_mapController == null || _markers.isEmpty) return;
    if (_markers.length == 1) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(_markers.first.position, 14),
      );
      return;
    }
    final lats = _markers.map((m) => m.position.latitude);
    final lngs = _markers.map((m) => m.position.longitude);
    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            lats.reduce((a, b) => a < b ? a : b),
            lngs.reduce((a, b) => a < b ? a : b),
          ),
          northeast: LatLng(
            lats.reduce((a, b) => a > b ? a : b),
            lngs.reduce((a, b) => a > b ? a : b),
          ),
        ),
        64,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GoogleMap(
          onMapCreated: (c) {
            _mapController = c;
            _fitBounds();
          },
          initialCameraPosition: const CameraPosition(
            target: LatLng(21.0287574, 105.8513649),
            zoom: 13,
          ),
          style: kGoogleMapStyle,
          markers: _markers,
          polylines: _polylines,
          myLocationEnabled: false,
          zoomControlsEnabled: true,
        ),
        // Day color legend
        if (widget.dayRoutes.isNotEmpty)
          Positioned(
            top: 12,
            left: 12,
            child: _DayLegend(dayRoutes: widget.dayRoutes),
          ),
      ],
    );
  }
}

class _DayLegend extends StatelessWidget {
  final List<ItineraryDayRoute> dayRoutes;
  const _DayLegend({required this.dayRoutes});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: List.generate(dayRoutes.length, (i) {
          final color = AppTheme.dayRouteColors[i % AppTheme.dayRouteColors.length];
          return Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 3,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Day ${dayRoutes[i].dayNumber}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
