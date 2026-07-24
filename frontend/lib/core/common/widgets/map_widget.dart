import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import 'package:frontend/core/domain/entities/map_item.dart';
import 'package:frontend/core/common/utils/map_style.dart';
import 'package:frontend/core/common/utils/marker_generator.dart';
import 'package:frontend/core/common/widgets/place_overview.dart';

// =====================================================
// MAP WIDGET — widget map tái sử dụng, nhận data qua props
// =====================================================

class MapWidget extends StatefulWidget {
  final List<MapItem> items;
  final String? selectedItemId;
  final void Function(MapItem item) onClickItem;
  final void Function() onMapClick;

  const MapWidget({
    super.key,
    required this.items,
    this.selectedItemId,
    required this.onClickItem,
    required this.onMapClick,
  });

  @override
  State<MapWidget> createState() => MapWidgetState();
}

class MapWidgetState extends State<MapWidget> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};

  MapItem? _hoveredItem;
  bool _cardHovered = false;
  Timer? _hideTimer;
  OverlayEntry? _cardOverlayEntry;

  final Map<String, MarkerVisual> _normalVisuals = {};
  final Map<String, MarkerVisual> _selectedVisuals = {};
  final Map<int, MarkerVisual> _clusterVisuals = {};
  Map<String, List<MapItem>> _markerMembers = {};
  final Map<String, Offset> _markerScreenCache = {};
  Timer? _cameraDebounce;
  DateTime? _lastHover;
  bool _buildingMarkers = false;

  void _onCameraMove(CameraPosition _) {
    _cancelHide();
    _hideCardOverlay();
    _cameraDebounce?.cancel();
    _cameraDebounce = Timer(const Duration(milliseconds: 150), () {
      if (mounted) _rebuildMarkers();
    });
  }

  void _showCardOverlay(MapItem item, Offset markerLocalPos) {
    _hideCardOverlay();
    _hoveredItem = item;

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
                    widget.onClickItem(item);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_cardOverlayEntry!);
    _refreshMarkerVisual(item.id);
  }

  void _hideCardOverlay() {
    _cardOverlayEntry?.remove();
    _cardOverlayEntry = null;
    if (_hoveredItem != null) {
      final prevId = _hoveredItem!.id;
      _hoveredItem = null;
      _refreshMarkerVisual(prevId);
    }
  }

  /// Đổi icon marker [itemId] tại chỗ (dùng bitmap đã cache sẵn), không
  /// tính lại toạ độ màn hình hay cụm marker — giữ hover mượt, tránh phải
  /// await round-trip qua platform channel mỗi lần rê chuột.
  void _refreshMarkerVisual(String itemId) {
    final bool selected = itemId == widget.selectedItemId || itemId == _hoveredItem?.id;
    final MarkerVisual? visual =
        selected ? _selectedVisuals[itemId] : _normalVisuals[itemId];
    if (visual == null) return;

    bool changed = false;
    final updated = <Marker>{};
    for (final m in _markers) {
      if (m.markerId.value == itemId) {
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
    if (_hideTimer != null) return; // đã có 1 lần hẹn giờ đang chạy, không reset lại
    _hideTimer = Timer(const Duration(milliseconds: 140), () {
      _hideTimer = null;
      if (!_cardHovered && mounted) _hideCardOverlay();
    });
  }

  void _cancelHide() {
    _hideTimer?.cancel();
    _hideTimer = null;
  }

  void _onMouseMove(Offset local) {
    if (_mapController == null) return;
    final now = DateTime.now();
    if (_lastHover != null && now.difference(_lastHover!).inMilliseconds < 25) return;
    _lastHover = now;

    // Icon marker (không selected) có bán kính hiển thị 15px, xem
    // `rPx = 15.0 * dpr` trong marker_generator.dart. +5px đệm cho dễ trúng.
    const double hitRadius = 20.0;
    // _markerScreenCache lưu toạ độ điểm neo (đầu nhọn dưới cùng của pin —
    // xem anchorYPx = glyphHPx trong marker_generator.dart), còn hình tròn
    // icon mà mắt thấy nằm cao hơn điểm đó ~28px (1.85 * bán kính icon).
    // Không bù lại độ lệch này thì vùng hover sẽ nằm dưới icon, không trúng.
    const double iconOffsetY = -28.0;
    MapItem? found;

    for (final entry in _markerMembers.entries) {
      if (entry.value.length != 1) continue; // bỏ qua marker cụm khi hover
      final anchor = _markerScreenCache[entry.key];
      if (anchor == null) continue;
      final dx = local.dx - anchor.dx;
      final dy = local.dy - (anchor.dy + iconOffsetY);
      if (dx * dx + dy * dy <= hitRadius * hitRadius) {
        found = entry.value.first;
        break;
      }
    }

    if (found?.id == _hoveredItem?.id) return;
    if (found != null) {
      _cancelHide();
      _showCardOverlay(found, _markerScreenCache[found.id]!);
    } else {
      _scheduleHide();
    }
  }

  /// Gộm các điểm gần nhau trên màn hình (trong bán kính [radiusPx]) thành 1 cụm,
  /// giống marker clustering của Google Maps / Mindtrip khi zoom xa.
  List<_ClusterGroup> _clusterItems(
    List<MapItem> items,
    Map<String, Offset> screenPos, {
    double radiusPx = 55,
  }) {
    final remaining = List<MapItem>.from(items);
    final groups = <_ClusterGroup>[];

    while (remaining.isNotEmpty) {
      final seed = remaining.removeAt(0);
      final seedPos = screenPos[seed.id];
      final group = <MapItem>[seed];

      if (seedPos != null) {
        remaining.removeWhere((other) {
          final p = screenPos[other.id];
          if (p == null) return false;
          final dx = p.dx - seedPos.dx;
          final dy = p.dy - seedPos.dy;
          if (dx * dx + dy * dy <= radiusPx * radiusPx) {
            group.add(other);
            return true;
          }
          return false;
        });
      }

      final avgLat = group.map((e) => e.lat).reduce((a, b) => a + b) / group.length;
      final avgLng = group.map((e) => e.lng).reduce((a, b) => a + b) / group.length;
      final key = group.length == 1
          ? group.first.id
          : 'cluster:${group.map((e) => e.id).join(',')}';
      groups.add(_ClusterGroup(key, LatLng(avgLat, avgLng), group));
    }
    return groups;
  }

  Future<void> _rebuildMarkers() async {
    if (_mapController == null || _buildingMarkers) return;
    _buildingMarkers = true;
    try {
      final validItems =
          widget.items.where((p) => p.lat != 0.0 || p.lng != 0.0).toList();
      if (validItems.isEmpty) {
        _markerMembers = {};
        _markerScreenCache.clear();
        if (mounted) setState(() => _markers = {});
        return;
      }

      final coords = await Future.wait(
        validItems.map((p) => _mapController!.getScreenCoordinate(LatLng(p.lat, p.lng))),
      );
      final screenPos = <String, Offset>{};
      for (int i = 0; i < validItems.length; i++) {
        screenPos[validItems[i].id] =
            Offset(coords[i].x.toDouble(), coords[i].y.toDouble());
      }

      final groups = _clusterItems(validItems, screenPos);

      final newMembers = <String, List<MapItem>>{};
      final newScreenCache = <String, Offset>{};
      for (final g in groups) {
        newMembers[g.key] = g.items;
        final pos = screenPos[g.items.first.id];
        if (pos != null) newScreenCache[g.key] = pos;
      }

      final results = await Future.wait(groups.map(_buildMarkerForGroup));

      _markerMembers = newMembers;
      _markerScreenCache
        ..clear()
        ..addAll(newScreenCache);

      if (mounted) setState(() => _markers = results.whereType<Marker>().toSet());
    } finally {
      _buildingMarkers = false;
    }
  }

  Future<Marker?> _buildMarkerForGroup(_ClusterGroup g) async {
    if (g.isCluster) {
      final count = g.items.length;
      _clusterVisuals[count] ??= await MarkerGenerator.createClusterMarker(count);
      final visual = _clusterVisuals[count]!;
      return Marker(
        markerId: MarkerId(g.key),
        position: g.position,
        icon: visual.icon,
        anchor: visual.anchor,
        zIndexInt: 3,
        onTap: () => _onClusterTap(g),
      );
    }

    final p = g.items.first;
    final bool sel = p.id == widget.selectedItemId || p.id == _hoveredItem?.id;
    if (!_normalVisuals.containsKey(p.id)) {
      _normalVisuals[p.id] = await MarkerGenerator.createSingleMarker(p, isSelected: false);
      _selectedVisuals[p.id] = await MarkerGenerator.createSingleMarker(p, isSelected: true);
    }
    final visual = sel ? _selectedVisuals[p.id]! : _normalVisuals[p.id]!;
    return Marker(
      markerId: MarkerId(p.id),
      position: LatLng(p.lat, p.lng),
      icon: visual.icon,
      anchor: visual.anchor,
      zIndexInt: sel ? 2 : 1,
      onTap: () {
        setState(() => _hoveredItem = null);
        widget.onClickItem(p);
      },
    );
  }

  Future<void> _onClusterTap(_ClusterGroup g) async {
    _cancelHide();
    _hideCardOverlay();
    final controller = _mapController;
    if (controller == null) return;
    final currentZoom = await controller.getZoomLevel();
    final targetZoom = (currentZoom + 2).clamp(1.0, 20.0).toDouble();
    controller.animateCamera(CameraUpdate.newLatLngZoom(g.position, targetZoom));
  }

  @override
  void didUpdateWidget(MapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length ||
        oldWidget.selectedItemId != widget.selectedItemId) {
      _rebuildMarkers();
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _cameraDebounce?.cancel();
    _cardOverlayEntry?.remove();
    super.dispose();
  }

  void panTo(MapItem item, {int zoom = 15}) {
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(item.lat, item.lng), zoom.toDouble()),
    );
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
              _rebuildMarkers();
            },
            style: kGoogleMapStyle,
            initialCameraPosition: const CameraPosition(
              target: LatLng(21.0287574, 105.8513649),
              zoom: 13,
            ),
            markers: _markers,
            myLocationEnabled: false,
            zoomControlsEnabled: false,
            onCameraMove: _onCameraMove,
            onTap: (_) {
              _cancelHide();
              _hideCardOverlay();
              widget.onMapClick();
            },
          ),
        ),
      ],
    );
  }
}

/// Nhóm 1 hoặc nhiều [MapItem] gần nhau trên màn hình, dùng cho marker clustering.
class _ClusterGroup {
  final String key;
  final LatLng position;
  final List<MapItem> items;

  const _ClusterGroup(this.key, this.position, this.items);

  bool get isCluster => items.length > 1;
}
