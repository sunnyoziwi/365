import 'dart:async';
import 'package:flutter/material.dart';
import 'package:frontend/core/domain/entities/itinerary_day.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/core/common/utils/map_style.dart';
import 'package:frontend/core/common/utils/price_tag.dart';
import 'package:frontend/core/data/models/conversation_model.dart';
import 'package:frontend/core/data/datasources/conversation_remote_datasource.dart';
import 'package:frontend/core/data/datasources/geocoding_remote_datasource.dart';
import 'package:frontend/core/data/datasources/places_remote_datasource.dart';
import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/core/common/widgets/itinerary_panel.dart';
import 'package:frontend/core/common/widgets/itinerary_map_view.dart';
import 'package:frontend/core/domain/entities/map_item.dart';
import 'package:frontend/core/common/utils/marker_generator.dart';
import 'package:frontend/features/trip/data/datasources/trip_remote_datasource.dart';
import 'package:frontend/features/trip/domain/entities/trip.dart';
import 'package:frontend/features/trip/presentation/widgets/nav_card.dart';
import 'package:frontend/features/trip/presentation/widgets/add_to_trip_dialog.dart';
import 'package:frontend/features/trip/presentation/widgets/trip_itinerary_list.dart';
import 'package:frontend/features/trip/presentation/widgets/place_detail_slide_panel.dart';

enum _ItineraryState { closed, panel, splitMap }

// ─────────────────────────────────────────────────────
// TRIP DETAIL PAGE
// ─────────────────────────────────────────────────────

class TripDetailPage extends StatefulWidget {
  final String tripId;
  final String title;
  final VoidCallback? onBack;
  final void Function(String conversationId)? onOpenChat;

  /// Tăng giá trị này (từ parent) để báo "Chats" section reload —
  /// dùng khi user vừa move 1 chat vào trip này từ tab Chat.
  final int refreshSignal;

  const TripDetailPage({
    super.key,
    required this.tripId,
    this.title = 'My Trip',
    this.onBack,
    this.onOpenChat,
    this.refreshSignal = 0,
  });

  @override
  State<TripDetailPage> createState() => _TripDetailPageState();
}

class _TripDetailPageState extends State<TripDetailPage> {
  TripDetail? _trip;
  bool _loading = true;

  // 'home' = AI assistant view, 'itinerary' = timeline view
  String _leftView = 'home';
  _ItineraryState _itineraryState = _ItineraryState.closed;
  int _suggestionIndex = 0;
  late final PageController _suggestionPageCtrl = PageController();
  late final TextEditingController _askController = TextEditingController();

  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  LatLng? _destinationLatLng;

  // Place detail panel
  PlaceModel? _panelPlace;
  bool _showPanel = false;

  // Chats đã được move vào trip này
  List<ConversationItem> _tripChats = [];
  bool _chatsLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTrip();
    _loadTripChats();
  }

  Future<void> _loadTripChats() async {
    setState(() => _chatsLoading = true);
    final chats = await ConversationService.fetchTripChats(widget.tripId);
    if (mounted)
      setState(() {
        _tripChats = chats;
        _chatsLoading = false;
      });
  }

  @override
  void didUpdateWidget(TripDetailPage old) {
    super.didUpdateWidget(old);
    if (old.refreshSignal != widget.refreshSignal) {
      _loadTripChats();
    }
  }

  Future<void> _loadTrip() async {
    setState(() => _loading = true);
    final trip = await TripService.fetchTripDetail(widget.tripId);
    if (trip != null) {
      setState(() {
        _trip = trip;
        _loading = false;
      });
      _buildMarkers(trip);
      GeocodingService.geocode(trip.destination).then((latlng) {
        if (latlng == null || !mounted) return;
        setState(() => _destinationLatLng = latlng);
        _mapController?.animateCamera(CameraUpdate.newLatLngZoom(latlng, 12));
      });
      return;
    }
    setState(() => _loading = false);
  }

  Future<void> _buildMarkers(TripDetail trip) async {
    final markers = <Marker>{};
    for (final day in trip.days) {
      for (final place in day.places) {
        if (place.lat == 0.0 && place.lng == 0.0) continue;
        debugPrint('[TripMap] name=${place.name} | category=${place.category} | rating=${place.rating}');
        final item = MapItem(
          id: place.placeId,
          lat: place.lat,
          lng: place.lng,
          title: place.name,
          categoryIcon: place.category,
          priceTag: priceTagForCategory(place.category),
        );
        final visual = await MarkerGenerator.createSingleMarker(item, isSelected: false);
        markers.add(Marker(
          markerId: MarkerId(place.placeId),
          position: LatLng(place.lat, place.lng),
          icon: visual.icon,
          anchor: visual.anchor,
        ));
      }
    }
    if (!mounted) return;
    setState(() => _markers = markers);
    if (_destinationLatLng != null && _mapController != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLngZoom(_destinationLatLng!, 13));
    } else if (markers.isNotEmpty && _mapController != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLng(markers.first.position));
    }
  }

  Future<void> _addPlaceToDay(int day, PlaceModel place) async {
    await TripService.addPlaceToDay(widget.tripId, day, place);

    // Cập nhật local state ngay
    setState(() {
      if (_trip == null) return;
      final tripDay = _trip!.days.firstWhere(
        (d) => d.day == day,
        orElse: () {
          final newDay = TripDay(day: day, places: []);
          _trip!.days.add(newDay);
          _trip!.days.sort((a, b) => a.day.compareTo(b.day));
          return newDay;
        },
      );
      tripDay.places.add(place);
      _buildMarkers(_trip!);
    });
  }

  void _openPanel(PlaceModel place) {
    setState(() {
      _panelPlace = place;
      _showPanel = true;
    });
  }

  void _closePanel() {
    setState(() => _showPanel = false);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _panelPlace = null);
    });
  }

  void _openAddPlaceSheet(int day) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (_) => AddToTripDialog(
        tripId: widget.tripId,
        day: day,
        destination: _trip?.destination ?? '',
        onAdd: (place) => _addPlaceToDay(day, place),
      ),
    );
  }

  @override
  void dispose() {
    _askController.dispose();
    _suggestionPageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _itineraryState == _ItineraryState.splitMap
              ? _buildSplitMapView()
              : Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildLeft()),
                          const SizedBox(width: 24),
                          Expanded(child: _buildRight()),
                        ],
                      ),
                    ),
                    // Place detail panel slide từ phải
                    if (_panelPlace != null)
                      PlaceDetailSlidePanel(
                        place: _panelPlace!,
                        isOpen: _showPanel,
                        onClose: _closePanel,
                      ),
                  ],
                ),
    );
  }

  // ── Left column ───────────────────────────────────

  Widget _buildLeft() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Back button
        InkWell(
          onTap: () =>
              widget.onBack != null ? widget.onBack!() : Navigator.pop(context),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.grey300),
            ),
            child: const Icon(Icons.arrow_back, size: 18),
          ),
        ),
        const SizedBox(height: 20),

        // Title
        Text(
          _trip?.title ?? widget.title,
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),

        // Content
        Expanded(
          child: _leftView == 'itinerary'
              ? SingleChildScrollView(child: _buildItineraryView())
              : _buildAssistantHome(),
        ),
      ],
    );
  }

  // ── AI assistant "home" view ───────────────────────

  List<Map<String, dynamic>> get _suggestions {
    final dest = _trip?.destination.isNotEmpty == true
        ? _trip!.destination
        : 'This place';
    return [
      {
        'text':
            '$dest is an amazing pick for desert landscapes and ancient sites. Want help getting started?',
        'chips': [
          'Top places to start',
          'Must-see highlights',
          'Hidden-gem ideas',
        ],
      },
      {
        'text':
            'I can help you build a day-by-day itinerary for $dest based on your dates and budget.',
        'chips': [
          'Plan my itinerary',
          'Suggest restaurants',
          'Find hidden gems',
        ],
      },
    ];
  }

  Widget _buildAssistantHome() {
    final suggestions = _suggestions;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Avatar + pagination
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Colors.black,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${_suggestionIndex + 1} of ${suggestions.length}',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.grey600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            _carouselArrow(Icons.chevron_left, _suggestionIndex > 0, () {
              _suggestionPageCtrl.previousPage(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOutCubic,
              );
            }),
            const SizedBox(width: 8),
            _carouselArrow(
              Icons.chevron_right,
              _suggestionIndex < suggestions.length - 1,
              () {
                _suggestionPageCtrl.nextPage(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeInOutCubic,
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Suggestion text + chips — PageView slide animation
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 80, maxHeight: 180),
          child: PageView.builder(
            controller: _suggestionPageCtrl,
            itemCount: suggestions.length,
            onPageChanged: (i) => setState(() => _suggestionIndex = i),
            itemBuilder: (_, i) =>
                _buildSuggestionContent(suggestions[i], key: ValueKey(i)),
          ),
        ),

        const SizedBox(height: 24),

        // Ask anything input
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppTheme.grey200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.add, color: Colors.grey),
                onPressed: () {},
              ),
              Expanded(
                child: TextField(
                  controller: _askController,
                  decoration: const InputDecoration(
                    hintText: 'Ask anything else...',
                    border: InputBorder.none,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.mic_none, color: AppTheme.grey500),
                onPressed: () {},
              ),
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.primary,
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_upward,
                      size: 16,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      if (_askController.text.trim().isEmpty) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Chat coming soon')),
                      );
                      _askController.clear();
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Chats đã move vào trip này
        _buildTripChatsSection(),
      ],
    );

    return SingleChildScrollView(child: content);
  }

  Widget _buildSuggestionContent(Map<String, dynamic> s, {required Key key}) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s['text'] as String,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: (s['chips'] as List<String>)
              .map(
                (c) => InkWell(
                  onTap: () => _askController.text = c,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.grey100,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      c,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildTripChatsSection() {
    if (_chatsLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (_tripChats.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Chats ${_tripChats.length}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            GestureDetector(
              onTap: _loadTripChats,
              child: Icon(Icons.refresh, size: 18, color: AppTheme.grey500),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._tripChats.map(
          (c) => InkWell(
            onTap: () => widget.onOpenChat?.call(c.conversationId),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.grey200),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      c.title.isNotEmpty ? c.title : 'New Chat',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppTheme.grey400,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _carouselArrow(IconData icon, bool enabled, VoidCallback onTap) =>
      InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Icon(
          icon,
          size: 22,
          color: enabled ? AppTheme.black87 : AppTheme.grey300,
        ),
      );

  // ── Itinerary view (shown when "Itinerary" card tapped) ───

  Widget _buildItineraryView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            InkWell(
              onTap: () => setState(() => _leftView = 'home'),
              child: Row(
                children: [
                  Icon(
                    Icons.arrow_back_ios_new,
                    size: 14,
                    color: AppTheme.grey600,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Back',
                    style: TextStyle(fontSize: 14, color: AppTheme.grey600),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_trip?.dates.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: AppTheme.grey600,
                ),
                const SizedBox(width: 6),
                Text(
                  _trip!.dates,
                  style: TextStyle(fontSize: 14, color: AppTheme.grey600),
                ),
              ],
            ),
          ),
        if (_trip != null)
          TripItineraryList(
            trip: _trip!,
            onAddPlace: _openAddPlaceSheet,
            onPlaceTap: _openPanel,
          ),
      ],
    );
  }

  // ── Right column ────────────────────────────────────

  List<ItineraryDayRoute> _buildDayRoutes() => (_trip?.days ?? [])
      .map((day) => ItineraryDayRoute(
            dayNumber: day.day,
            places: day.places
                .where((p) => p.lat != 0.0 || p.lng != 0.0)
                .map((p) => ItineraryPlace(
                      id: p.placeId,
                      name: p.name,
                      category: p.category,
                      lat: p.lat,
                      lng: p.lng,
                    ))
                .toList(),
          ))
      .toList();

  List<ItineraryDayData> get _itineraryDayData {
    final trip = _trip;
    if (trip == null) return [];
    return List.generate(trip.effectiveDayCount, (i) {
      final day = i + 1;
      final tripDay = trip.days.where((d) => d.day == day).firstOrNull;
      return ItineraryDayData(
        dayNumber: day,
        label: 'Day $day',
        places: tripDay?.places.map((p) => p.name).toList() ?? [],
      );
    });
  }

  // ── Split view: itinerary list (trái) | route map (phải), full trang ──
  Widget _buildSplitMapView() {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ItineraryPanel(
                  isOpen: true,
                  widthFraction: 1.0,
                  onClose: () =>
                      setState(() => _itineraryState = _ItineraryState.closed),
                  totalDays: _trip?.numDays ?? 1,
                  days: _itineraryDayData,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ItineraryMapView(
                    dayRoutes: _buildDayRoutes(),
                    onPlaceTap: _openPanel,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_panelPlace != null)
                      PlaceDetailSlidePanel(
                        place: _panelPlace!,
                        isOpen: _showPanel,
                        onClose: _closePanel,
                      ),
      ],
    );
  }

  Widget _buildRight() {
    final trip = _trip;
    final days = _itineraryDayData;

    return Stack(
      children: [
        // ── Main right column ─────────────────────
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_add_alt,
                        size: 16,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Invite',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                CircleIconButton(icon: Icons.ios_share),
                const SizedBox(width: 8),
                CircleIconButton(icon: Icons.more_horiz),
              ],
            ),
            const SizedBox(height: 16),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 4,
              children: [
                NavCard(
                  icon: Icons.lightbulb_outline,
                  label: 'Ideas',
                  onTap: _comingSoon,
                ),
                NavCard(
                  icon: Icons.description_outlined,
                  label: 'Itinerary',
                  onTap: () =>
                      setState(() => _itineraryState = _ItineraryState.panel),
                ),
                NavCard(
                  icon: Icons.event_note_outlined,
                  label: 'Bookings',
                  onTap: _comingSoon,
                ),
                NavCard(
                  icon: Icons.perm_media_outlined,
                  label: 'Media',
                  onTap: _comingSoon,
                ),
                NavCard(
                  icon: Icons.info_outline,
                  label: 'Trip preferences',
                  onTap: _comingSoon,
                ),
                NavCard(
                  icon: Icons.calendar_month_outlined,
                  label: 'Calendar',
                  onTap: _comingSoon,
                ),
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _buildMap(),
              ),
            ),
          ],
        ),

        // ── Itinerary panel slides from right ─────
        if (_itineraryState == _ItineraryState.panel)
          Positioned.fill(
            child: ItineraryPanel(
              isOpen: true,
              onClose: () =>
                  setState(() => _itineraryState = _ItineraryState.closed),
              onShowMap: () =>
                  setState(() => _itineraryState = _ItineraryState.splitMap),
              totalDays: trip?.numDays ?? 1,
              days: days,
            ),
          ),
      ],
    );
  }

  void _comingSoon() => ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Coming soon')));

  // ── Map ───────────────────────────────────────────

  Widget _buildMap() => GoogleMap(
    onMapCreated: (c) {
      _mapController = c;
      final dest = _destinationLatLng;
      if (dest != null) {
        c.animateCamera(CameraUpdate.newLatLngZoom(dest, 13));
      } else if (_markers.isNotEmpty) {
        c.animateCamera(CameraUpdate.newLatLng(_markers.first.position));
      }
    },
    initialCameraPosition: CameraPosition(
      target: _destinationLatLng ?? const LatLng(21.0287574, 105.8513649),
      zoom: 12,
    ),
    style: kGoogleMapStyle,
    markers: _markers,
    myLocationEnabled: false,
    zoomControlsEnabled: true,
  );
}
