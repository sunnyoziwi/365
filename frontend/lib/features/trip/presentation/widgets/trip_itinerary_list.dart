import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/features/trip/domain/entities/trip.dart';

class TripItineraryList extends StatelessWidget {
  final TripDetail trip;
  final void Function(int day) onAddPlace;
  final void Function(PlaceModel place) onPlaceTap;

  const TripItineraryList({
    super.key,
    required this.trip,
    required this.onAddPlace,
    required this.onPlaceTap,
  });

  @override
  Widget build(BuildContext context) {
    final maxDay = trip.effectiveDayCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(maxDay, (i) {
        final dayNum = i + 1;
        final dayData = trip.days.firstWhere(
          (d) => d.day == dayNum,
          orElse: () => TripDay(day: dayNum, places: []),
        );
        return _DaySection(
          dayNum: dayNum,
          day: dayData,
          onAddPlace: onAddPlace,
          onPlaceTap: onPlaceTap,
        );
      }),
    );
  }
}

class _DaySection extends StatelessWidget {
  final int dayNum;
  final TripDay day;
  final void Function(int day) onAddPlace;
  final void Function(PlaceModel place) onPlaceTap;

  const _DaySection({
    required this.dayNum,
    required this.day,
    required this.onAddPlace,
    required this.onPlaceTap,
  });

  @override
  Widget build(BuildContext context) {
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
          _EmptyDay(dayNum: dayNum, onAddPlace: onAddPlace)
        else ...[
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Column(
              children: day.places
                  .map((p) => _TimelineNode(place: p, onTap: () => onPlaceTap(p)))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // + Add button
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 24),
          child: InkWell(
            onTap: () => onAddPlace(dayNum),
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
}

class _EmptyDay extends StatelessWidget {
  final int dayNum;
  final void Function(int day) onAddPlace;

  const _EmptyDay({required this.dayNum, required this.onAddPlace});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 6),
      child: GestureDetector(
        onTap: () => onAddPlace(dayNum),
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
  }
}

class _TimelineNode extends StatelessWidget {
  final PlaceModel place;
  final VoidCallback onTap;

  const _TimelineNode({required this.place, required this.onTap});

  @override
  Widget build(BuildContext context) {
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
              onTap: onTap,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.grey200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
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
                          errorBuilder: (_, _, _) => Container(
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
}
