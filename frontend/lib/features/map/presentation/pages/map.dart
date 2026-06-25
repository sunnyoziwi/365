import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../domain/entities/map_item.dart';
import '../bloc/map_bloc.dart';
import '../bloc/map_event.dart';
import '../bloc/map_state.dart';
import '../utils/map_style.dart';
import '../utils/marker_generator.dart';
import 'package:frontend/features/place/presentation/widgets/place_overview.dart';

// =====================================================
// MAP PAGE — kết nối BLoC, bọc MapWidget
// =====================================================

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  @override
  void initState() {
    super.initState();
    context.read<MapBloc>().add(LoadMapItemsEvent('hanoi'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<MapBloc, MapState>(
        builder: (context, state) {
          if (state is MapLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is MapError) {
            return Center(child: Text(state.message));
          } else if (state is MapLoaded) {
            return Stack(
              children: [
                MapWidget(
                  items: state.items,
                  selectedItemId: state.highlightedItemId,
                  onClickItem: (item) =>
                      context.read<MapBloc>().add(HighlightMapItemEvent(item.id)),
                  onMapClick: () =>
                      context.read<MapBloc>().add(HighlightMapItemEvent('')),
                ),
                Positioned(
                  top: 50,
                  left: 16,
                  child: FloatingActionButton(
                    mini: true,
                    backgroundColor: Colors.white,
                    onPressed: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black),
                  ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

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

  final Map<String, BitmapDescriptor> _normalIcons = {};
  final Map<String, BitmapDescriptor> _selectedIcons = {};
  final Map<String, Offset> _markerScreenCache = {};
  Timer? _cameraDebounce;
  DateTime? _lastHover;
  bool _buildingMarkers = false;

  void _onCameraMove(CameraPosition _) {
    _cancelHide();
    _hideCardOverlay();
    _cameraDebounce?.cancel();
    _cameraDebounce = Timer(const Duration(milliseconds: 150), () {
      if (mounted) _updateMarkerScreenCache();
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
    );
    Overlay.of(context).insert(_cardOverlayEntry!);
    _buildAllMarkers();
  }

  void _hideCardOverlay() {
    _cardOverlayEntry?.remove();
    _cardOverlayEntry = null;
    if (_hoveredItem != null) {
      _hoveredItem = null;
      _buildAllMarkers();
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 180), () {
      if (!_cardHovered && mounted) _hideCardOverlay();
    });
  }

  void _cancelHide() {
    _hideTimer?.cancel();
    _hideTimer = null;
  }

  Future<void> _updateMarkerScreenCache() async {
    if (_mapController == null) return;
    final validItems = widget.items.where((p) => p.lat != 0.0).toList();
    final coords = await Future.wait(
      validItems.map((p) => _mapController!.getScreenCoordinate(LatLng(p.lat, p.lng))),
    );
    for (int i = 0; i < validItems.length; i++) {
      _markerScreenCache[validItems[i].id] =
          Offset(coords[i].x.toDouble(), coords[i].y.toDouble());
    }
  }

  void _onMouseMove(Offset local) {
    if (_mapController == null) return;
    final now = DateTime.now();
    if (_lastHover != null && now.difference(_lastHover!).inMilliseconds < 25) return;
    _lastHover = now;

    const double hitW = 80.0;
    const double hitH = 20.0;
    MapItem? found;

    for (final p in widget.items) {
      if (p.lat == 0.0) continue;
      final center = _markerScreenCache[p.id];
      if (center == null) continue;
      if ((local.dx - center.dx).abs() <= hitW &&
          (local.dy - center.dy).abs() <= hitH) {
        found = p;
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

  Future<void> _buildAllMarkers() async {
    if (_buildingMarkers) return;
    _buildingMarkers = true;
    try {
      final results = await Future.wait(
        widget.items
            .where((p) => p.lat != 0.0 || p.lng != 0.0)
            .map(_buildMarker),
      );
      if (mounted) setState(() => _markers = results.whereType<Marker>().toSet());
      _updateMarkerScreenCache();
    } finally {
      _buildingMarkers = false;
    }
  }

  Future<Marker?> _buildMarker(MapItem p) async {
    final bool sel = p.id == widget.selectedItemId || p.id == _hoveredItem?.id;
    if (!_normalIcons.containsKey(p.id)) {
      _normalIcons[p.id] = await MarkerGenerator.createCustomMarker(p, isSelected: false);
      _selectedIcons[p.id] = await MarkerGenerator.createCustomMarker(p, isSelected: true);
    }
    return Marker(
      markerId: MarkerId(p.id),
      position: LatLng(p.lat, p.lng),
      icon: sel ? _selectedIcons[p.id]! : _normalIcons[p.id]!,
      zIndexInt: sel ? 2 : 1,
      onTap: () {
        setState(() => _hoveredItem = null);
        widget.onClickItem(p);
      },
    );
  }

  @override
  void didUpdateWidget(MapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length ||
        oldWidget.selectedItemId != widget.selectedItemId) {
      _buildAllMarkers();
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
              _buildAllMarkers();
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
