import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/itinerary/domain/entities/itinerary_day.dart';
import 'package:frontend/features/tour/data/models/tour_model.dart';
import 'package:frontend/features/itinerary/presentation/widgets/itinerary_panel.dart';

// =====================================================
// TOUR DETAIL PAGE
// =====================================================

class TourDetailPage extends StatefulWidget {
  final TourModel tour;
  const TourDetailPage({super.key, required this.tour});

  @override
  State<TourDetailPage> createState() => _TourDetailPageState();
}

class _TourDetailPageState extends State<TourDetailPage> {
  bool _itineraryPanelOpen = false;

  List<ItineraryDayData> get _itineraryDays => widget.tour.itinerary
      .asMap()
      .entries
      .map(
        (e) => ItineraryDayData(
          dayNumber: e.key + 1,
          label: e.value.day,
          content: e.value.content,
        ),
      )
      .toList();

  @override
  Widget build(BuildContext context) {
    final tour = widget.tour;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(
        children: [
          // ── Left column ────────────────────────
          Expanded(
            flex: 11,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(Icons.arrow_back, size: 18),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title
                  Text(
                    tour.title,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111111),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Meta chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MetaChip(label: tour.duration, icon: Icons.schedule),
                      _MetaChip(
                        label: tour.mainLocation,
                        icon: Icons.location_on,
                      ),
                      if (tour.price != 'Liên hệ')
                        _MetaChip(label: tour.price, icon: Icons.attach_money),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Description / overview
                  if (tour.itinerary.isNotEmpty)
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Overview',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111111),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${tour.numDays}-day journey through ${tour.location}.',
                              style: const TextStyle(
                                fontSize: 15,
                                color: Color(0xFF444444),
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Included
                            const Text(
                              'What\'s included',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111111),
                              ),
                            ),
                            const SizedBox(height: 10),
                            ...tour.included.map(
                              (s) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      size: 16,
                                      color: AppTheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        s,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF333333),
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Excluded
                            const Text(
                              'Not included',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111111),
                              ),
                            ),
                            const SizedBox(height: 10),
                            ...tour.excluded.map(
                              (s) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.cancel_outlined,
                                      size: 16,
                                      color: Colors.red.shade400,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        s,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF555555),
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Book CTA
                            if (tour.link.isNotEmpty)
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () {},
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Text(
                                    'Book This Tour',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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

          // ── Right column ────────────────────────
          Expanded(
            flex: 9,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 24, 32, 24),
              child: Stack(
                children: [
                  // Nav grid
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top action row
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
                                  Icons.share,
                                  size: 16,
                                  color: AppTheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Share',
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
                        childAspectRatio: 2.4,
                        children: [
                          _navCard(Icons.lightbulb_outline, 'Overview', () {}),
                          _navCard(
                            Icons.description_outlined,
                            'Itinerary',
                            () => setState(() => _itineraryPanelOpen = true),
                          ),
                          _navCard(Icons.attach_money, 'Pricing', () {}),
                          _navCard(Icons.perm_media_outlined, 'Gallery', () {}),
                          _navCard(Icons.info_outline, 'Included', () {}),
                          _navCard(Icons.language, 'Book Online', () {}),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Day highlights
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${tour.numDays} Days · ${tour.location}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF555555),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: tour.itinerary.length,
                                  separatorBuilder: (_, __) => Divider(
                                    color: Colors.grey.shade200,
                                    height: 16,
                                  ),
                                  itemBuilder: (_, i) {
                                    final d = tour.itinerary[i];
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          d.day,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF111111),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          d.content,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF666666),
                                            height: 1.5,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // ── Itinerary panel ──────────────
                  if (_itineraryPanelOpen)
                    Positioned.fill(
                      child: ItineraryPanel(
                        isOpen: _itineraryPanelOpen,
                        onClose: () =>
                            setState(() => _itineraryPanelOpen = false),
                        totalDays: tour.numDays,
                        days: _itineraryDays,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleIconBtn(IconData icon) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.grey.shade300),
    ),
    child: Icon(icon, size: 16, color: Colors.grey.shade700),
  );

  Widget _navCard(IconData icon, String label, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.black87),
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
}

class _MetaChip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _MetaChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.grey.shade100,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.grey.shade600),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}
