import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/core/common/utils/map_style.dart';
import 'package:frontend/core/common/utils/price_tag.dart';
import 'package:frontend/core/common/widgets/place_overview.dart';
import 'package:frontend/core/data/datasources/directions_remote_datasource.dart';
import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/core/domain/entities/itinerary_day.dart';
import 'package:frontend/core/domain/entities/map_item.dart';
import 'package:frontend/core/common/utils/marker_generator.dart';

class ItineraryMapView extends StatefulWidget {
  final List<ItineraryDayRoute> dayRoutes;
  final void Function(PlaceModel place)? onPlaceTap;

  const ItineraryMapView({super.key, required this.dayRoutes, this.onPlaceTap});

  @override
  State<ItineraryMapView> createState() => _ItineraryMapViewState();
}

class _ItineraryMapViewState extends State<ItineraryMapView> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  // ── Hover popup (giống MapWidget dùng ở chat) ──────────
  final Map<String, MapItem> _itemByMarkerKey = {};
  final Map<String, Offset> _markerScreenCache = {};
  final Map<String, MarkerVisual> _normalVisuals = {};
  final Map<String, MarkerVisual> _selectedVisuals = {};
  String? _hoveredKey;
  bool _cardHovered = false;
  Timer? _hideTimer;
  Timer? _cameraDebounce;
  OverlayEntry? _cardOverlayEntry;
  DateTime? _lastHover;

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

  @override
  void dispose() {
    _hideTimer?.cancel();
    _cameraDebounce?.cancel();
    _cardOverlayEntry?.remove();
    super.dispose();
  }

  Future<void> _buildMarkersAndRoutes() async {
    final markers = <Marker>{};
    final polylines = <Polyline>{};
    _itemByMarkerKey.clear();
    _normalVisuals.clear();
    _selectedVisuals.clear();

    for (int i = 0; i < widget.dayRoutes.length; i++) {
      final day = widget.dayRoutes[i];
      final color = AppTheme.dayRouteColors[i % AppTheme.dayRouteColors.length];
      final valid = day.places.where((p) => p.lat != 0.0 || p.lng != 0.0).toList();

      // Markers
      for (final place in valid) {
        final key = '${place.id}_d$i';
        final item = MapItem(
          id: key,
          lat: place.lat,
          lng: place.lng,
          title: place.name,
          categoryIcon: place.category,
          priceTag: priceTagForCategory(place.category),
          rawData: PlaceModel(
            placeId: place.id,
            name: place.name,
            lat: place.lat,
            lng: place.lng,
            category: place.category,
            price: priceTagForCategory(place.category),
          ),
        );
        _itemByMarkerKey[key] = item;
        _normalVisuals[key] = await MarkerGenerator.createSingleMarker(item, isSelected: false);
        _selectedVisuals[key] = await MarkerGenerator.createSingleMarker(item, isSelected: true);
        final visual = _normalVisuals[key]!;
        markers.add(Marker(
          markerId: MarkerId(key),
          position: LatLng(place.lat, place.lng),
          icon: visual.icon,
          anchor: visual.anchor,
        ));
      }

      // Route polyline
      if (valid.length >= 2) {
        final points = await DirectionsService.fetchWalkingRoute(
          valid.map((p) => LatLng(p.lat, p.lng)).toList(),
        );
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
    _refreshMarkerScreenCache();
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

  // ── Hover popup logic (adapt từ MapWidget dùng ở chat) ─────

  Future<void> _refreshMarkerScreenCache() async {
    final controller = _mapController;
    if (controller == null || _itemByMarkerKey.isEmpty) return;
    final cache = <String, Offset>{};
    for (final entry in _itemByMarkerKey.entries) {
      final p = await controller.getScreenCoordinate(
        LatLng(entry.value.lat, entry.value.lng),
      );
      cache[entry.key] = Offset(p.x.toDouble(), p.y.toDouble());
    }
    if (mounted) {
      setState(() {
        _markerScreenCache
          ..clear()
          ..addAll(cache);
      });
    }
  }

  void _onCameraMove(CameraPosition _) {
    _cancelHide();
    _hideCardOverlay();
    _cameraDebounce?.cancel();
    _cameraDebounce = Timer(const Duration(milliseconds: 150), () {
      if (mounted) _refreshMarkerScreenCache();
    });
  }

  void _onMouseMove(Offset local) {
    if (_mapController == null) return;
    final now = DateTime.now();
    if (_lastHover != null && now.difference(_lastHover!).inMilliseconds < 25) return;
    _lastHover = now;

    // Icon marker (không selected) có bán kính hiển thị 15px + đệm 5px.
    const double hitRadius = 20.0;
    // _markerScreenCache lưu điểm neo (đầu nhọn dưới cùng pin), icon tròn
    // hiển thị nằm cao hơn điểm đó ~28px — xem marker_generator.dart.
    const double iconOffsetY = -28.0;
    String? foundKey;

    for (final entry in _markerScreenCache.entries) {
      final dx = local.dx - entry.value.dx;
      final dy = local.dy - (entry.value.dy + iconOffsetY);
      if (dx * dx + dy * dy <= hitRadius * hitRadius) {
        foundKey = entry.key;
        break;
      }
    }

    if (foundKey == _hoveredKey) return;
    if (foundKey != null) {
      _cancelHide();
      _showCardOverlay(foundKey, _markerScreenCache[foundKey]!);
    } else {
      _scheduleHide();
    }
  }

  void _showCardOverlay(String key, Offset markerLocalPos) {
    _hideCardOverlay();
    _hoveredKey = key;
    final item = _itemByMarkerKey[key];
    if (item == null) return;

    final RenderBox? mapBox = context.findRenderObject() as RenderBox?;
    final Offset globalPos =
        mapBox != null ? mapBox.localToGlobal(markerLocalPos) : markerLocalPos;

    const double cardW = 284;
    const double cardH = 360;
    const double gap = 14;
    final screenSize = MediaQueryData.fromView(
      WidgetsBinding.instance.platformDispatcher.views.first,
    ).size;

    double left = globalPos.dx - cardW / 2;
    double top = globalPos.dy - cardH - gap;
    left = left.clamp(8.0, screenSize.width - cardW - 8);
    if (top < 8) top = globalPos.dy + gap;
    top = top.clamp(8.0, screenSize.height - cardH - 8);

    _cardOverlayEntry = OverlayEntry(
      builder: (_) => Positioned(
        left: left,
        top: top,
        child: PointerInterceptor(
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1 - t) * 6),
                  child: child,
                ),
              ),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) {
                  _cardHovered = true;
                  _cancelHide();
                },
                onExit: (_) {
                  _cardHovered = false;
                  _scheduleHide();
                },
                child: PlaceOverviewCard(
                  place: item.rawData,
                  onTap: () {
                    _hideCardOverlay();
                    widget.onPlaceTap?.call(item.rawData);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_cardOverlayEntry!);
    _refreshMarkerVisual(key);
  }

  void _hideCardOverlay() {
    _cardOverlayEntry?.remove();
    _cardOverlayEntry = null;
    if (_hoveredKey != null) {
      final prevKey = _hoveredKey!;
      _hoveredKey = null;
      _refreshMarkerVisual(prevKey);
    }
  }

  void _refreshMarkerVisual(String key) {
    final bool selected = key == _hoveredKey;
    final visual = selected ? _selectedVisuals[key] : _normalVisuals[key];
    if (visual == null) return;

    bool changed = false;
    final updated = <Marker>{};
    for (final m in _markers) {
      if (m.markerId.value == key) {
        changed = true;
        updated.add(m.copyWith(
          iconParam: visual.icon,
          anchorParam: visual.anchor,
          zIndexIntParam: selected ? 2 : 1,
        ));
      } else {
        updated.add(m);
      }
    }
    if (changed && mounted) setState(() => _markers = updated);
  }

  void _scheduleHide() {
    if (_hideTimer != null) return;
    _hideTimer = Timer(const Duration(milliseconds: 140), () {
      _hideTimer = null;
      if (!_cardHovered && mounted) _hideCardOverlay();
    });
  }

  void _cancelHide() {
    _hideTimer?.cancel();
    _hideTimer = null;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        MouseRegion(
          onHover: (e) => _onMouseMove(e.localPosition),
          onExit: (_) {
            if (!_cardHovered) _scheduleHide();
          },
          child: GoogleMap(
            onMapCreated: (c) {
              _mapController = c;
              _fitBounds();
              _refreshMarkerScreenCache();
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
            onCameraMove: _onCameraMove,
          ),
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
