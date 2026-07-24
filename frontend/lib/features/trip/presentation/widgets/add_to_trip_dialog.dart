import 'dart:async';
import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/core/data/datasources/places_remote_datasource.dart';
import 'package:frontend/core/data/models/place_model.dart';

// ─────────────────────────────────────────────────────
// ADD TO TRIP DIALOG — giống Mindtrip image 3
// Search places → chọn → thêm vào ngày
// ─────────────────────────────────────────────────────

class AddToTripDialog extends StatefulWidget {
  final String tripId;
  final int day;
  final String destination;
  final Future<void> Function(PlaceModel) onAdd;

  const AddToTripDialog({
    super.key,
    required this.tripId,
    required this.day,
    required this.destination,
    required this.onAdd,
  });

  @override
  State<AddToTripDialog> createState() => _AddToTripDialogState();
}

class _AddToTripDialogState extends State<AddToTripDialog> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<PlaceModel> _results = [];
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
    final results = await PlacesService.search(q);
    if (mounted) {
      setState(() {
        _results = results;
        _searching = false;
      });
    }
  }

  void _onSearchChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(v));
  }

  Future<void> _addPlace(PlaceModel place) async {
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
  final PlaceModel place;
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
            color: Colors.black.withValues(alpha: 0.04),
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
                          errorBuilder: (_, _, _) => Container(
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
                              color: Colors.black.withValues(alpha: 0.1),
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
                        color: Colors.black.withValues(alpha: 0.35),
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
