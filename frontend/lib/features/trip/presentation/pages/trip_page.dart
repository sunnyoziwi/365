import 'dart:async';
import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:syncfusion_flutter_datepicker/datepicker.dart';
import 'package:frontend/features/trip/presentation/pages/trip_detail_page.dart';

// ─────────────────────────────────────────────────────
// MODEL
// ─────────────────────────────────────────────────────

class Trip {
  final String tripId;
  String title;
  final String destination;
  final String destinationPlaceId;
  final String dates;
  final int numDays;
  final String companions;
  final String budget;
  final String currency;
  String imageUrl;

  Trip({
    required this.tripId,
    required this.title,
    required this.destination,
    this.destinationPlaceId = '',
    required this.dates,
    this.numDays = 1,
    required this.companions,
    required this.budget,
    required this.currency,
    required this.imageUrl,
  });

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
    tripId: j['trip_id'] ?? '',
    title: j['title'] ?? 'New Trip',
    destination: j['destination'] ?? '',
    destinationPlaceId: j['destination_place_id'] ?? '',
    dates: j['dates'] ?? '',
    numDays: j['num_days'] ?? 1,
    companions: j['companions'] ?? 'Solo',
    budget: j['budget'] ?? 'Medium',
    currency: j['currency'] ?? 'VND',
    imageUrl: j['image_url'] ?? '',
  );
}

// ─────────────────────────────────────────────────────
// SERVICE
// ─────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────
// AUTOCOMPLETE MODEL
// ─────────────────────────────────────────────────────

class _PlaceSuggestion {
  final String placeId;
  final String name;
  final String description;
  final String photoUrl;

  _PlaceSuggestion({
    required this.placeId,
    required this.name,
    required this.description,
    required this.photoUrl,
  });

  factory _PlaceSuggestion.fromJson(Map<String, dynamic> j) => _PlaceSuggestion(
    placeId: j['place_id'] ?? '',
    name: j['name'] ?? '',
    description: j['description'] ?? '',
    photoUrl: j['photo_url'] ?? '',
  );
}

class TripService {
  static Future<List<Trip>> fetchTrips() async {
    try {
      final r = await http.get(Uri.parse('http://localhost:8000/api/trips'));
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
      Uri.parse('http://localhost:8000/api/trips'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    if (r.statusCode == 200) return Trip.fromJson(jsonDecode(r.body));
    return null;
  }

  static Future<List<_PlaceSuggestion>> fetchAutocomplete(String q) async {
    if (q.trim().length < 2) return [];
    try {
      final r = await http.get(
        Uri.parse(
          'http://localhost:8000/api/places/autocomplete?q=${Uri.encodeComponent(q)}',
        ),
      );
      if (r.statusCode == 200) {
        return (jsonDecode(r.body) as List)
            .map((j) => _PlaceSuggestion.fromJson(j))
            .toList();
      }
    } catch (e) {
      debugPrint('Autocomplete error: $e');
    }
    return [];
  }

  static Future<void> deleteTrip(String id) =>
      http.delete(Uri.parse('http://localhost:8000/api/trips/$id'));

  static Future<void> renameTrip(String id, String title) => http.patch(
    Uri.parse('http://localhost:8000/api/trips/$id'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'title': title}),
  );

  static Future<void> updateTrip(String id, Map<String, dynamic> data) =>
      http.patch(
        Uri.parse('http://localhost:8000/api/trips/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

  /// Lấy ảnh destination theo place_id — không lưu URL trực tiếp
  /// vì photo reference của Google có thể đổi/expire theo thời gian.
  static Future<String?> fetchPlacePhoto(String placeId) async {
    if (placeId.isEmpty) return null;
    try {
      final r = await http.get(
        Uri.parse('http://localhost:8000/api/places/photo/$placeId'),
      );
      if (r.statusCode == 200) {
        final url = jsonDecode(r.body)['photo_url'] as String?;
        return (url != null && url.isNotEmpty) ? url : null;
      }
    } catch (_) {}
    return null;
  }

  /// Fallback: lấy ảnh theo tên destination khi không có place_id
  static Future<String?> fetchDestinationPhoto(String destination) async {
    if (destination.trim().isEmpty) return null;
    try {
      final r = await http.get(
        Uri.parse(
          'http://localhost:8000/api/places/destination-photo'
          '?q=${Uri.encodeComponent(destination)}',
        ),
      );
      if (r.statusCode == 200) {
        final url = jsonDecode(r.body)['photo_url'] as String?;
        return (url != null && url.isNotEmpty) ? url : null;
      }
    } catch (_) {}
    return null;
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

    // Lưu vào DB qua PATCH
    await http.patch(
      Uri.parse('http://localhost:8000/api/trips/$tripId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'image_url': dataUrl}),
    );
    return dataUrl;
  }
}

// ─────────────────────────────────────────────────────
// TRIP PAGE
// ─────────────────────────────────────────────────────

class TripPage extends StatefulWidget {
  final void Function(String tripId, String title)? onOpenTrip;
  const TripPage({super.key, this.onOpenTrip});
  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  List<Trip> _trips = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final t = await TripService.fetchTrips();
    setState(() {
      _trips = t;
      _loading = false;
    });
  }

  void _openCreate() async {
    final trip = await showDialog<Trip>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          TripCreationDialog(onCreated: (data) => TripService.createTrip(data)),
    );
    if (trip != null) {
      // Insert ngay để UI phản hồi tức thì
      setState(() => _trips.insert(0, trip));
      // Reload từ DB để lấy data đầy đủ + trigger _TripCard mới
      // với đúng destinationPlaceId → _maybeFetchPhoto() chạy lại
      await _load();
    }
  }

  Future<void> _delete(Trip t) async {
    await TripService.deleteTrip(t.tripId);
    setState(() => _trips.remove(t));
  }

  Future<void> _rename(Trip t) async {
    final ctrl = TextEditingController(text: t.title);
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rename trip'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (res != null && res.isNotEmpty) {
      await TripService.renameTrip(t.tripId, res);
      setState(() => t.title = res);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────
              Row(
                children: [
                  const Text(
                    'Your trips',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1A1A1A),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: _openCreate,
                    icon: const Icon(Icons.add, size: 18, color: Colors.white),
                    label: const Text(
                      'New trip',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Body ────────────────────────────────
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _trips.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.map_outlined,
                              size: 64,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No trips yet',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade400,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _openCreate,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                              ),
                              child: const Text(
                                'Create your first trip',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 340,
                                mainAxisSpacing: 24,
                                crossAxisSpacing: 24,
                                childAspectRatio: 1.35,
                              ),
                          itemCount: _trips.length,
                          itemBuilder: (_, i) => _TripCard(
                            key: ValueKey(_trips[i].tripId),
                            trip: _trips[i],
                            onDelete: () => _delete(_trips[i]),
                            onRename: () => _rename(_trips[i]),
                            onOpenTrip: widget.onOpenTrip,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// TRIP IMAGE PICKER — hover vào ảnh → hiện nút upload
// ─────────────────────────────────────────────────────

class _TripImagePicker extends StatefulWidget {
  final String tripId;
  final String imageUrl;
  final void Function(String url) onUploaded;

  const _TripImagePicker({
    required this.tripId,
    required this.imageUrl,
    required this.onUploaded,
  });

  @override
  State<_TripImagePicker> createState() => _TripImagePickerState();
}

class _TripImagePickerState extends State<_TripImagePicker> {
  bool _hovered = false;
  bool _uploading = false;
  String? _localUrl; // ảnh sau khi upload

  Future<void> _upload() async {
    setState(() => _uploading = true);
    try {
      final url = await TripService.pickAndUploadImage(widget.tripId);
      if (url != null && mounted) {
        setState(() => _localUrl = url);
        widget.onUploaded(url);
      }
    } catch (e) {
      debugPrint('Upload error: \$e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayUrl = _localUrl ?? widget.imageUrl;
    final isPlaceholder =
        displayUrl.isEmpty ||
        displayUrl.contains('placehold') ||
        displayUrl.contains('unsplash');

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: SizedBox(
        width: 120,
        height: 120,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Ảnh
              displayUrl.startsWith('data:')
                  // base64 data URL
                  ? Image.network(
                      displayUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: Colors.grey.shade200),
                    )
                  : Image.network(
                      displayUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey.shade200,
                        child: const Icon(
                          Icons.image_outlined,
                          color: Colors.grey,
                          size: 32,
                        ),
                      ),
                    ),

              // Overlay khi hover
              if (_hovered || _uploading)
                Container(
                  color: Colors.black.withOpacity(0.45),
                  child: _uploading
                      ? const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : Center(
                          child: GestureDetector(
                            onTap: _upload,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.9),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isPlaceholder
                                        ? Icons.add_photo_alternate_outlined
                                        : Icons.edit_outlined,
                                    size: 20,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isPlaceholder ? 'Add photo' : 'Change',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// TRIP CARD
// ─────────────────────────────────────────────────────

class _TripCard extends StatefulWidget {
  final Trip trip;
  final VoidCallback onDelete;
  final VoidCallback onRename;
  final void Function(String tripId, String title)? onOpenTrip;
  const _TripCard({
    super.key,
    required this.trip,
    required this.onDelete,
    required this.onRename,
    this.onOpenTrip,
  });

  @override
  State<_TripCard> createState() => _TripCardState();
}

class _TripCardState extends State<_TripCard> {
  String? _fetchedImageUrl;

  @override
  void initState() {
    super.initState();
    _maybeFetchPhoto();
  }

  @override
  void didUpdateWidget(_TripCard old) {
    super.didUpdateWidget(old);
    if (old.trip.destinationPlaceId != widget.trip.destinationPlaceId) {
      setState(() => _fetchedImageUrl = null);
      _maybeFetchPhoto();
    }
  }

  void _maybeFetchPhoto() {
    final trip = widget.trip;
    if (trip.imageUrl.isNotEmpty) return; // đã có ảnh upload thủ công

    if (trip.destinationPlaceId.isNotEmpty) {
      // Có place_id → fetch chính xác
      TripService.fetchPlacePhoto(trip.destinationPlaceId).then((url) {
        if (mounted && url != null) setState(() => _fetchedImageUrl = url);
      });
    } else if (trip.destination.isNotEmpty) {
      // Không có place_id (user gõ tay) → search theo tên
      TripService.fetchDestinationPhoto(trip.destination).then((url) {
        if (mounted && url != null) setState(() => _fetchedImageUrl = url);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;

    // Đang fetch ảnh: imageUrl rỗng + chưa có fetchedImageUrl
    final bool isLoadingPhoto =
        trip.imageUrl.isEmpty &&
        _fetchedImageUrl == null &&
        trip.destinationPlaceId.isNotEmpty;

    final img = trip.imageUrl.isNotEmpty ? trip.imageUrl : _fetchedImageUrl;

    final subtitle = [
      if (trip.destination.isNotEmpty) trip.destination,
      '${trip.numDays} day${trip.numDays > 1 ? 's' : ''}',
    ].join(' · ');

    return GestureDetector(
      onTap: () {
        if (widget.onOpenTrip != null) {
          widget.onOpenTrip!(trip.tripId, trip.title);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  TripDetailPage(tripId: trip.tripId, title: trip.title),
            ),
          );
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background image / shimmer / fallback
            if (isLoadingPhoto)
              // Shimmer skeleton khi đang fetch ảnh
              _ShimmerBox()
            else if (img != null && img.isNotEmpty)
              Image.network(
                img,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _FallbackImage(),
                loadingBuilder: (ctx, child, progress) =>
                    progress == null ? child : _ShimmerBox(),
              )
            else
              _FallbackImage(),

            // Gradient overlay
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.55),
                      Colors.black.withOpacity(0.0),
                    ],
                    stops: const [0.0, 0.55],
                  ),
                ),
              ),
            ),

            // 3-dot menu
            Positioned(
              top: 12,
              right: 12,
              child: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == "rename")
                    widget.onRename();
                  else if (v == "delete")
                    widget.onDelete();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: Colors.grey.shade700,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Rename',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 16, color: Colors.red),
                        SizedBox(width: 8),
                        Text(
                          'Delete',
                          style: TextStyle(fontSize: 14, color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ],
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.35),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.more_horiz,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),

            // Title + subtitle
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    trip.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// CREATION DIALOG
// ─────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────
// SUGGESTION ITEM — row trong autocomplete dropdown
// ─────────────────────────────────────────────────────

class _SuggestionItem extends StatefulWidget {
  final _PlaceSuggestion suggestion;
  final bool isSelected;
  final VoidCallback onTap;

  const _SuggestionItem({
    required this.suggestion,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_SuggestionItem> createState() => _SuggestionItemState();
}

class _SuggestionItemState extends State<_SuggestionItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          color: widget.isSelected
              ? AppTheme.primary.withOpacity(0.08)
              : (_hovered ? Colors.grey.shade50 : Colors.white),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              // Ảnh địa điểm
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: widget.suggestion.photoUrl.isNotEmpty
                    ? Image.network(
                        widget.suggestion.photoUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(),
                      )
                    : _placeholder(),
              ),
              const SizedBox(width: 12),
              // Tên + mô tả
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.suggestion.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    if (widget.suggestion.description != widget.suggestion.name)
                      Text(
                        widget.suggestion.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (widget.isSelected)
                const Icon(Icons.check, size: 16, color: AppTheme.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: Colors.grey.shade100,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Icon(
      Icons.location_on_outlined,
      color: Colors.grey.shade400,
      size: 20,
    ),
  );
}

class TripCreationDialog extends StatefulWidget {
  final Future<Trip?> Function(Map<String, dynamic>) onCreated;
  const TripCreationDialog({super.key, required this.onCreated});
  @override
  State<TripCreationDialog> createState() => _TripCreationDialogState();
}

class _TripCreationDialogState extends State<TripCreationDialog> {
  final _pc = PageController();
  int _page = 0;
  String _dest = '',
      _dates = '',
      _comp = 'Solo',
      _budget = 'Medium',
      _curr = 'VND';
  String _destPlaceId = '';
  final _budgetCtrl = TextEditingController();
  bool _saving = false;

  final _syms = {'VND': '₫', 'USD': r'$', 'THB': '฿', 'IDR': 'Rp', 'MYR': 'RM'};

  String _fmt(DateTime d) {
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${m[d.month - 1]} ${d.day}';
  }

  Future<void> _next() async {
    if (_page < 3) {
      _pc.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
      setState(() => _page++);
    } else {
      setState(() => _saving = true);
      final trip = await widget.onCreated({
        'title': 'Trip to $_dest',
        'destination': _dest,
        'dates': _dates,
        'companions': _comp,
        'budget': _budgetCtrl.text.isNotEmpty
            ? '${_syms[_curr]} ${_budgetCtrl.text}'
            : _budget,
        'currency': _curr,
        'destination_place_id': _destPlaceId,
      });
      if (mounted) Navigator.of(context).pop(trip);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: Container(
      width: 500,
      height: 650,
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _page > 0
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                      onPressed: () {
                        _pc.previousPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeInOut,
                        );
                        setState(() => _page--);
                      },
                    )
                  : const SizedBox(width: 40),
              Text(
                'Step ${_page + 1} of 4',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.grey.shade500,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: PageView(
              controller: _pc,
              physics: const NeverScrollableScrollPhysics(),
              children: [_where(), _when(), _who(), _overview()],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed:
                  (_dest.isEmpty && _page == 0) ||
                      (_dates.isEmpty && _page == 1) ||
                      _saving
                  ? null
                  : _next,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _page == 3 ? 'Create Trip' : 'Next',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
            ),
          ),
        ],
      ),
    ),
  );

  // Autocomplete state
  List<_PlaceSuggestion> _suggestions = [];
  bool _searching = false;
  final _destCtrl = TextEditingController();

  Timer? _debounce;

  Future<void> _onDestChanged(String v) async {
    setState(() {
      _dest = v;
      _destPlaceId = '';
    });
    if (v.trim().length < 2) {
      _debounce?.cancel();
      setState(() {
        _suggestions = [];
        _searching = false;
      });
      return;
    }
    _debounce?.cancel();
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      if (!mounted) return;
      final results = await TripService.fetchAutocomplete(v);
      if (mounted)
        setState(() {
          _suggestions = results;
          _searching = false;
        });
    });
  }

  Widget _where() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Where to?',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF1A1A1A),
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'Where do you want to go?',
        style: TextStyle(color: Colors.grey, fontSize: 16),
      ),
      const SizedBox(height: 24),

      // Search box
      TextField(
        controller: _destCtrl,
        autofocus: true,
        onChanged: _onDestChanged,
        decoration: InputDecoration(
          hintText: 'Search destination...',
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
          suffixIcon: _dest.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    _destCtrl.clear();
                    setState(() {
                      _dest = '';
                      _destPlaceId = '';
                      _suggestions = [];
                    });
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
          ),
        ),
      ),
      const SizedBox(height: 4),

      // Dropdown suggestions — dùng Expanded + ListView tránh overflow
      if (_suggestions.isNotEmpty)
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ListView(
                padding: EdgeInsets.zero,
                children: _suggestions
                    .map(
                      (s) => _SuggestionItem(
                        suggestion: s,
                        isSelected: _dest == s.name || _dest == s.description,
                        onTap: () => setState(() {
                          _dest = s.name;
                          _destCtrl.text = s.name;
                          _destPlaceId = s.placeId;
                          _suggestions = [];
                        }),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        )
      else if (_dest.isEmpty) ...[
        // Popular chips khi chưa search
        const SizedBox(height: 12),
        const Text(
          'Popular',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: const Color(0xFF2A2A2A),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              ['Đà Nẵng', 'Hà Nội', 'TP.HCM', 'Sapa', 'Đà Lạt', 'Nha Trang']
                  .map(
                    (n) => ActionChip(
                      label: Text(n),
                      onPressed: () {
                        _destCtrl.text = n;
                        _onDestChanged(n);
                      },
                      backgroundColor: _dest == n
                          ? AppTheme.primary.withOpacity(0.08)
                          : Colors.grey.shade100,
                      side: BorderSide(
                        color: _dest == n
                            ? AppTheme.primary
                            : Colors.transparent,
                      ),
                    ),
                  )
                  .toList(),
        ),
      ],
    ],
  );

  Widget _when() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'When?',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF1A1A1A),
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'Select your travel dates',
        style: TextStyle(color: Colors.grey, fontSize: 16),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade200),
            borderRadius: BorderRadius.circular(16),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SfDateRangePicker(
              view: DateRangePickerView.month,
              selectionMode: DateRangePickerSelectionMode.range,
              minDate: DateTime.now(),
              startRangeSelectionColor: AppTheme.primary,
              endRangeSelectionColor: AppTheme.primary,
              rangeSelectionColor: AppTheme.primary.withOpacity(0.1),
              todayHighlightColor: AppTheme.primary,
              onSelectionChanged: (args) {
                if (args.value is PickerDateRange) {
                  final s = args.value.startDate;
                  final e = args.value.endDate ?? s;
                  if (s != null && e != null)
                    setState(() => _dates = '${_fmt(s)} - ${_fmt(e)}');
                }
              },
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Center(
        child: Text(
          _dates.isEmpty ? 'Select a date range' : 'Selected: $_dates',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _dates.isEmpty ? Colors.grey : AppTheme.primary,
          ),
        ),
      ),
    ],
  );

  Widget _who() => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Who's going?",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _box('Solo', Icons.person, _comp, (v) => setState(() => _comp = v)),
            _box(
              'Couple',
              Icons.favorite,
              _comp,
              (v) => setState(() => _comp = v),
            ),
            _box(
              'Family',
              Icons.family_restroom,
              _comp,
              (v) => setState(() => _comp = v),
            ),
            _box(
              'Friends',
              Icons.groups,
              _comp,
              (v) => setState(() => _comp = v),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Budget',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _box('Budget', Icons.attach_money, _budget, (v) {
              setState(() {
                _budget = v;
                _budgetCtrl.clear();
              });
            }),
            _box('Medium', Icons.money, _budget, (v) {
              setState(() {
                _budget = v;
                _budgetCtrl.clear();
              });
            }),
            _box('Luxury', Icons.diamond, _budget, (v) {
              setState(() {
                _budget = v;
                _budgetCtrl.clear();
              });
            }),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _budgetCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Custom amount',
                  prefixText: '${_syms[_curr]} ',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (v) {
                  if (v.isNotEmpty) setState(() => _budget = '');
                },
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _curr,
                  items: ['VND', 'USD', 'THB', 'IDR', 'MYR']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _curr = v!),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _overview() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Ready?',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF1A1A1A),
        ),
      ),
      const SizedBox(height: 8),
      const Text(
        'Review your trip',
        style: TextStyle(color: Colors.grey, fontSize: 15),
      ),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            _sum(
              Icons.location_on,
              'Destination',
              _dest.isEmpty ? 'Not set' : _dest,
            ),
            const Divider(height: 24),
            _sum(
              Icons.calendar_month,
              'Dates',
              _dates.isEmpty ? 'Not set' : _dates,
            ),
            const Divider(height: 24),
            _sum(Icons.group, 'Companions', _comp),
            const Divider(height: 24),
            _sum(
              Icons.account_balance_wallet,
              'Budget',
              _budgetCtrl.text.isNotEmpty
                  ? '${_syms[_curr]} ${_budgetCtrl.text}'
                  : (_budget.isNotEmpty ? _budget : 'Not set'),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _box(
    String label,
    IconData icon,
    String cur,
    void Function(String) onTap,
  ) {
    final sel = label == cur;
    return GestureDetector(
      onTap: () => onTap(label),
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          color: sel ? AppTheme.primary.withOpacity(0.08) : Colors.grey.shade50,
          border: Border.all(
            color: sel ? AppTheme.primary : Colors.grey.shade200,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: sel ? AppTheme.primary : Colors.grey.shade600),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                color: sel ? AppTheme.primary : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sum(IconData icon, String label, String value) => Row(
    children: [
      Icon(icon, color: Colors.grey.shade600, size: 18),
      const SizedBox(width: 12),
      Text(label, style: const TextStyle(fontSize: 14, color: Colors.grey)),
      const Spacer(),
      Text(
        value,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1A1A1A),
        ),
      ),
    ],
  );
}

class NumericTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue o, TextEditingValue n) {
    if (n.text.isEmpty) return n.copyWith(text: '');
    final d = n.text.replaceAll(RegExp(r'[^\d]'), '');
    if (d.isEmpty) return n.copyWith(text: '');
    final chars = d.split('').reversed.toList();
    String fmt = '';
    for (int i = 0; i < chars.length; i++) {
      if (i > 0 && i % 3 == 0) fmt = '.$fmt';
      fmt = '${chars[i]}$fmt';
    }
    return n.copyWith(
      text: fmt,
      selection: TextSelection.collapsed(offset: fmt.length),
    );
  }
}
// ─────────────────────────────────────────────────────
// TRIP CARD IMAGE PLACEHOLDERS
// ─────────────────────────────────────────────────────

class _ShimmerBox extends StatefulWidget {
  const _ShimmerBox();
  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: [
              (_ctrl.value - 0.3).clamp(0.0, 1.0),
              _ctrl.value.clamp(0.0, 1.0),
              (_ctrl.value + 0.3).clamp(0.0, 1.0),
            ],
            colors: const [
              Color(0xFFE0E0E0),
              Color(0xFFF5F5F5),
              Color(0xFFE0E0E0),
            ],
          ),
        ),
      ),
    );
  }
}

class _FallbackImage extends StatelessWidget {
  const _FallbackImage();
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFB0BEC5), Color(0xFF78909C)],
      ),
    ),
    child: const Center(
      child: Icon(Icons.landscape_outlined, color: Colors.white54, size: 48),
    ),
  );
}
