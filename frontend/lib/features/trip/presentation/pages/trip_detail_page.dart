import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:frontend/features/itinerary/domain/entities/itinerary_day.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/map/presentation/utils/map_style.dart';
import 'package:frontend/features/conversation/data/models/conversation_model.dart';
import 'package:frontend/features/conversation/data/datasources/conversation_remote_datasource.dart';
import 'package:frontend/features/itinerary/presentation/widgets/itinerary_panel.dart';
import 'package:frontend/features/itinerary/presentation/widgets/itinerary_map_view.dart';
import 'package:frontend/features/map/domain/entities/map_item.dart';
import 'package:frontend/features/map/presentation/utils/marker_generator.dart';

enum _ItineraryState { closed, panel, splitMap }

// ─────────────────────────────────────────────────────
// MODELS
// ─────────────────────────────────────────────────────

class TripPlace {
  final String placeId;
  final String name;
  final String address;
  final String category;
  final List<String> photoUrls;
  final double rating;
  final double lat;
  final double lng;
  final String description;

  TripPlace({
    required this.placeId,
    required this.name,
    required this.address,
    required this.category,
    required this.photoUrls,
    required this.rating,
    required this.lat,
    required this.lng,
    required this.description,
  });

  factory TripPlace.fromJson(Map<String, dynamic> j) => TripPlace(
    placeId: j['place_id'] ?? '',
    name: j['name'] ?? '',
    address: j['address'] ?? '',
    category: j['category'] ?? '',
    photoUrls: List<String>.from(j['photo_urls'] ?? []),
    rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
    lat: (j['lat'] as num?)?.toDouble() ?? 0.0,
    lng: (j['lng'] as num?)?.toDouble() ?? 0.0,
    description: j['description'] ?? '',
  );

  String get imageUrl => photoUrls.isNotEmpty ? photoUrls[0] : '';
}

class TripDay {
  final int day;
  List<TripPlace> places;

  TripDay({required this.day, required this.places});

  factory TripDay.fromJson(Map<String, dynamic> j) => TripDay(
    day: j['day'] as int? ?? 1,
    places: (j['places'] as List? ?? [])
        .map((p) => TripPlace.fromJson(p))
        .toList(),
  );
}

class TripDetail {
  final String tripId;
  final String title;
  final String destination;
  final String dates;
  final String imageUrl;
  List<TripDay> days;
  final int numDays;

  TripDetail({
    required this.tripId,
    required this.title,
    required this.destination,
    required this.dates,
    required this.imageUrl,
    required this.days,
    required this.numDays,
  });

  factory TripDetail.fromJson(Map<String, dynamic> j) => TripDetail(
    tripId: j['trip_id'] ?? '',
    title: j['title'] ?? '',
    destination: j['destination'] ?? '',
    dates: j['dates'] ?? '',
    imageUrl: j['image_url'] ?? '',
    numDays: j['num_days'] as int? ?? 1,
    days: (j['days'] as List? ?? []).map((d) => TripDay.fromJson(d)).toList(),
  );
}

// ─────────────────────────────────────────────────────
// SEARCH RESULT
// ─────────────────────────────────────────────────────

class SearchPlace {
  final String placeId;
  final String name;
  final String address;
  final String city;
  final String category;
  final List<String> photoUrls;
  final double rating;
  final int reviewCount;
  final double lat;
  final double lng;
  final String description;

  SearchPlace({
    required this.placeId,
    required this.name,
    required this.address,
    required this.city,
    required this.category,
    required this.photoUrls,
    required this.rating,
    required this.reviewCount,
    required this.lat,
    required this.lng,
    required this.description,
  });

  factory SearchPlace.fromJson(Map<String, dynamic> j) => SearchPlace(
    placeId: j['place_id'] ?? '',
    name: j['name'] ?? '',
    address: j['address'] ?? '',
    city: j['city'] ?? '',
    category: j['category'] ?? '',
    photoUrls: List<String>.from(j['photo_urls'] ?? []),
    rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
    reviewCount: j['review_count'] as int? ?? 0,
    lat: (j['lat'] as num?)?.toDouble() ?? 0.0,
    lng: (j['lng'] as num?)?.toDouble() ?? 0.0,
    description: j['description'] ?? '',
  );

  String get imageUrl => photoUrls.isNotEmpty ? photoUrls[0] : '';

  String get reviewStr => reviewCount >= 1000
      ? '(${(reviewCount / 1000).toStringAsFixed(1)}k)'
      : '($reviewCount)';
}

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
  TripPlace? _panelPlace;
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
    try {
      final r = await http.get(
        Uri.parse('http://localhost:8000/api/trips/${widget.tripId}'),
      );
      if (r.statusCode == 200) {
        final trip = TripDetail.fromJson(jsonDecode(r.body));
        setState(() {
          _trip = trip;
          _loading = false;
        });
        _buildMarkers(trip);
        _geocodeDestination(trip.destination);
        return;
      }
    } catch (e) {
      debugPrint('Load trip error: $e');
    }
    setState(() => _loading = false);
  }


  String _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('restaurant') || c.contains('food') || c.contains('vietnamese')) return '🍽';
    if (c.contains('cafe') || c.contains('coffee')) return '☕';
    if (c.contains('bar') || c.contains('drink')) return '🍸';
    if (c.contains('hotel') || c.contains('lodging') || c.contains('resort')) return '🏨';
    if (c.contains('museum') || c.contains('gallery')) return '🏛';
    if (c.contains('park') || c.contains('garden')) return '🌿';
    if (c.contains('beach')) return '🏖';
    if (c.contains('temple') || c.contains('pagoda')) return '⛩';
    if (c.contains('shop') || c.contains('mall')) return '🛍';
    return '📍';
  }

  String _priceTag(String category) {
    final c = category.toLowerCase();
    if (c.contains('luxury') || c.contains('fine dining')) return '\$\$\$';
    if (c.contains('hotel') || c.contains('resort') || c.contains('restaurant')) return '\$\$';
    return '\$';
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
          categoryIcon: _categoryIcon(place.category),
          priceTag: _priceTag(place.category),
        );
        final icon = await MarkerGenerator.createCustomMarker(item, isSelected: false);
        markers.add(Marker(
          markerId: MarkerId(place.placeId),
          position: LatLng(place.lat, place.lng),
          icon: icon,
          anchor: const Offset(0.5, 1.0),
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

  Future<void> _geocodeDestination(String destination) async {
    if (destination.isEmpty) return;
    const key = 'AIzaSyBBfIajnMMISVqJX3CHnf622VW6hLpHe0Q';
    try {
      final r = await http.get(Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json?address=${Uri.encodeComponent(destination)}&key=$key',
      ));
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        final results = data['results'] as List?;
        if (results != null && results.isNotEmpty) {
          final loc = results[0]['geometry']['location'];
          final latlng = LatLng((loc['lat'] as num).toDouble(), (loc['lng'] as num).toDouble());
          if (mounted) setState(() => _destinationLatLng = latlng);
          _mapController?.animateCamera(CameraUpdate.newLatLngZoom(latlng, 12));
        }
      }
    } catch (e) {
      debugPrint('Geocode error: $e');
    }
  }

  Future<void> _addPlaceToDay(int day, SearchPlace place) async {
    final data = {
      'place_id': place.placeId,
      'name': place.name,
      'address': place.address,
      'category': place.category,
      'photo_urls': place.photoUrls,
      'rating': place.rating,
      'lat': place.lat,
      'lng': place.lng,
      'description': place.description,
    };

    await http.post(
      Uri.parse(
        'http://localhost:8000/api/trips/${widget.tripId}/days/$day/places',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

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
      tripDay.places.add(
        TripPlace(
          placeId: place.placeId,
          name: place.name,
          address: place.address,
          category: place.category,
          photoUrls: place.photoUrls,
          rating: place.rating,
          lat: place.lat,
          lng: place.lng,
          description: place.description,
        ),
      );
      _buildMarkers(_trip!);
    });
  }

  void _openPanel(TripPlace place) {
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
      builder: (_) => _AddToTripDialog(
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
                if (_panelPlace != null) _buildDetailPanel(_panelPlace!),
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
        _buildItinerary(),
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

  Widget _buildRight() {
    final trip = _trip;
    final days = trip == null
        ? <ItineraryDayData>[]
        : List.generate(
            trip.numDays > 0
                ? trip.numDays
                : (trip.days.isEmpty
                      ? 1
                      : trip.days
                            .map((d) => d.day)
                            .reduce((a, b) => a > b ? a : b)),
            (i) {
              final day = i + 1;
              final tripDay = trip.days.where((d) => d.day == day).firstOrNull;
              return ItineraryDayData(
                dayNumber: day,
                label: 'Day $day',
                places: tripDay?.places.map((p) => p.name).toList() ?? [],
              );
            },
          );

    // ── Split view: itinerary list | route map ────────
    if (_itineraryState == _ItineraryState.splitMap) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 300,
            child: ItineraryPanel(
              isOpen: true,
              onClose: () =>
                  setState(() => _itineraryState = _ItineraryState.closed),
              totalDays: trip?.numDays ?? 1,
              days: days,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ItineraryMapView(dayRoutes: _buildDayRoutes()),
            ),
          ),
        ],
      );
    }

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
                _circleIconBtn(Icons.ios_share),
                const SizedBox(width: 8),
                _circleIconBtn(Icons.more_horiz),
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
                _navCard(Icons.lightbulb_outline, 'Ideas', () => _comingSoon()),
                _navCard(
                  Icons.description_outlined,
                  'Itinerary',
                  () => setState(
                      () => _itineraryState = _ItineraryState.panel),
                ),
                _navCard(
                    Icons.event_note_outlined, 'Bookings', () => _comingSoon()),
                _navCard(
                    Icons.perm_media_outlined, 'Media', () => _comingSoon()),
                _navCard(Icons.info_outline, 'Trip preferences',
                    () => _comingSoon()),
                _navCard(Icons.calendar_month_outlined, 'Calendar',
                    () => _comingSoon()),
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

  Widget _circleIconBtn(IconData icon) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppTheme.grey300),
    ),
    child: Icon(icon, size: 16, color: AppTheme.grey700),
  );

  Widget _navCard(IconData icon, String label, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.grey200),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppTheme.black87),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildItinerary() {
    final trip = _trip;
    if (trip == null) return const SizedBox();

    // Dùng numDays từ DB — đúng số ngày user set khi tạo trip
    final maxDay = trip.numDays > 0
        ? trip.numDays
        : (trip.days.isEmpty
              ? 1
              : trip.days.map((d) => d.day).reduce((a, b) => a > b ? a : b));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(maxDay, (i) {
        final dayNum = i + 1;
        final dayData = trip.days.firstWhere(
          (d) => d.day == dayNum,
          orElse: () => TripDay(day: dayNum, places: []),
        );
        return _buildDaySection(dayNum, dayData);
      }),
    );
  }

  Widget _buildDaySection(int dayNum, TripDay day) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        // Day header
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.black87,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Day $dayNum',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${day.places.length} places',
              style: TextStyle(fontSize: 14, color: AppTheme.grey500),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Places timeline
        if (day.places.isEmpty)
          _buildEmptyDay(dayNum)
        else ...[
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Column(
              children: day.places
                  .map((p) => _buildTimelineNode(dayNum, p))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // + Add button
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 24),
          child: InkWell(
            onTap: () => _openAddPlaceSheet(dayNum),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.grey300),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 16, color: AppTheme.grey600),
                  const SizedBox(width: 6),
                  Text(
                    'Add',
                    style: TextStyle(fontSize: 13, color: AppTheme.grey600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyDay(int dayNum) => Padding(
    padding: const EdgeInsets.only(bottom: 12, left: 6),
    child: GestureDetector(
      onTap: () => _openAddPlaceSheet(dayNum),
      child: Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppTheme.grey50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.grey200,
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.add_circle_outline,
              color: AppTheme.grey400,
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              'Add places to Day $dayNum',
              style: TextStyle(color: AppTheme.grey500, fontSize: 14),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildTimelineNode(int day, TripPlace place) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline dot + line
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 18),
                decoration: const BoxDecoration(
                  color: AppTheme.link,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(child: Container(width: 2, color: AppTheme.grey200)),
            ],
          ),
          const SizedBox(width: 16),

          // Card — tap → mở PlaceDetailPanel
          Expanded(
            child: GestureDetector(
              onTap: () => _openPanel(place),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.grey200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Category badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.grey100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              place.category,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.grey600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            place.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppTheme.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (place.address.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on,
                                  size: 12,
                                  color: AppTheme.grey400,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    place.address,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.grey500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          if (place.description.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              place.description,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.grey600,
                                height: 1.4,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Thumbnail
                    if (place.imageUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          place.imageUrl,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 80,
                            height: 80,
                            color: AppTheme.grey100,
                            child: const Icon(Icons.image, color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppTheme.grey100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.place,
                          color: AppTheme.grey300,
                          size: 32,
                        ),
                      ),
                  ],
                ),
              ), // Container
            ), // GestureDetector
          ),
        ],
      ),
    );
  }

  Widget _buildDetailPanel(TripPlace place) {
    return AnimatedSlide(
      offset: _showPanel ? Offset.zero : const Offset(1, 0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: 420,
          height: double.infinity,
          color: Colors.white,
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppTheme.grey200),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _closePanel,
                      padding: EdgeInsets.zero,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        place.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ảnh
                      if (place.imageUrl.isNotEmpty)
                        Image.network(
                          place.imageUrl,
                          width: double.infinity,
                          height: 220,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 220,
                            color: AppTheme.grey100,
                          ),
                        )
                      else
                        Container(
                          height: 220,
                          color: AppTheme.grey100,
                          child: const Icon(
                            Icons.place,
                            size: 48,
                            color: Colors.grey,
                          ),
                        ),

                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Tên + rating
                            Text(
                              place.name,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (place.rating > 0)
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    size: 16,
                                    color: AppTheme.starRating,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${place.rating}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            const SizedBox(height: 8),

                            // Category
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.grey100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                place.category,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.grey700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Address
                            if (place.address.isNotEmpty)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 16,
                                    color: AppTheme.grey500,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      place.address,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.grey600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            const SizedBox(height: 12),

                            // Description
                            if (place.description.isNotEmpty) ...[
                              const Divider(),
                              const SizedBox(height: 8),
                              Text(
                                place.description,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppTheme.grey700,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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

// ─────────────────────────────────────────────────────
// ADD TO TRIP DIALOG — giống Mindtrip image 3
// Search places → chọn → thêm vào ngày
// ─────────────────────────────────────────────────────

class _AddToTripDialog extends StatefulWidget {
  final String tripId;
  final int day;
  final String destination;
  final Future<void> Function(SearchPlace) onAdd;

  const _AddToTripDialog({
    required this.tripId,
    required this.day,
    required this.destination,
    required this.onAdd,
  });

  @override
  State<_AddToTripDialog> createState() => _AddToTripDialogState();
}

class _AddToTripDialogState extends State<_AddToTripDialog> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<SearchPlace> _results = [];
  bool _searching = false;
  final Set<String> _added = {};

  // Filter tabs
  final _filters = [
    'For you',
    'Things to do',
    'Restaurants',
    'Stays',
    'Locations',
  ];
  int _filterIdx = 0;

  @override
  void initState() {
    super.initState();
    // Load gợi ý mặc định theo destination
    _search(
      widget.destination.isNotEmpty ? widget.destination : 'popular places',
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) return;
    setState(() => _searching = true);
    try {
      final resp = await http.post(
        Uri.parse('http://localhost:8000/api/places/search'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'query': q}),
      );
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List;
        setState(() {
          _results = list.map((j) => SearchPlace.fromJson(j)).toList();
          _searching = false;
        });
        return;
      }
    } catch (_) {}
    setState(() => _searching = false);
  }

  void _onSearchChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(v));
  }

  Future<void> _addPlace(SearchPlace place) async {
    setState(() => _added.add(place.placeId));
    await widget.onAdd(place);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 600,
        height: 700,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 0),
              child: Row(
                children: [
                  Text(
                    'Add to Day ${widget.day}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Destination chip
            if (widget.destination.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.grey100,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 14,
                        color: AppTheme.grey600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.destination,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.grey700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: 16,
                        color: AppTheme.grey500,
                      ),
                    ],
                  ),
                ),
              ),

            // Search box
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: TextField(
                controller: _ctrl,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search places...',
                  prefixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Icon(Icons.search, color: Colors.grey),
                  filled: true,
                  fillColor: AppTheme.grey50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.grey200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.grey200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.link),
                  ),
                ),
              ),
            ),

            // Filter tabs
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_filters.length, (i) {
                    final sel = _filterIdx == i;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _filterIdx = i);
                          _search('${_filters[i]} ${widget.destination}');
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: sel ? AppTheme.black87 : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: sel
                                  ? AppTheme.black87
                                  : AppTheme.grey300,
                            ),
                          ),
                          child: Text(
                            _filters[i],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: sel
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: sel ? Colors.white : AppTheme.black87,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),

            const SizedBox(height: 12),
            Divider(height: 1, color: AppTheme.grey200),

            // Results grid
            Expanded(
              child: _results.isEmpty && !_searching
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search,
                            size: 40,
                            color: AppTheme.grey300,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Search for places to add',
                            style: TextStyle(color: AppTheme.grey400),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(20),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.85,
                          ),
                      itemCount: _results.length,
                      itemBuilder: (_, i) => _SearchResultCard(
                        place: _results[i],
                        isAdded: _added.contains(_results[i].placeId),
                        onAdd: () => _addPlace(_results[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// SEARCH RESULT CARD (trong dialog)
// ─────────────────────────────────────────────────────

class _SearchResultCard extends StatelessWidget {
  final SearchPlace place;
  final bool isAdded;
  final VoidCallback onAdd;

  const _SearchResultCard({
    required this.place,
    required this.isAdded,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final img = place.imageUrl;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.grey200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: AspectRatio(
              aspectRatio: 1.3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  img.isNotEmpty
                      ? Image.network(
                          img,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppTheme.grey100,
                            child: const Icon(Icons.image, color: Colors.grey),
                          ),
                        )
                      : Container(
                          color: AppTheme.grey100,
                          child: const Icon(Icons.place, color: Colors.grey),
                        ),

                  // Add button góc trên phải
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: isAdded ? null : onAdd,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isAdded ? AppTheme.link : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isAdded ? Icons.check : Icons.add,
                              size: 13,
                              color: isAdded ? Colors.white : AppTheme.black87,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              isAdded ? 'Added' : 'Add',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isAdded ? Colors.white : AppTheme.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Info icon
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.35),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.info_outline,
                        size: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Info
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppTheme.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 11,
                        color: AppTheme.grey500,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        place.category,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.grey500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    place.city.isNotEmpty ? place.city : place.address,
                    style: TextStyle(fontSize: 11, color: AppTheme.grey500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  if (place.reviewCount > 0)
                    Row(
                      children: [
                        const Icon(
                          Icons.favorite,
                          size: 11,
                          color: Colors.redAccent,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${place.reviewCount} people',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.grey500,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
