import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/itinerary/domain/entities/itinerary_day.dart';

// =====================================================
// ITINERARY PANEL — slide từ phải, dùng chung cho
// TripDetailPage và TourDetailPage
// =====================================================

class ItineraryPanel extends StatefulWidget {
  final bool isOpen;
  final VoidCallback onClose;
  final VoidCallback? onShowMap;
  final String title;
  final int totalDays;
  final List<ItineraryDayData> days;
  final double widthFraction;

  const ItineraryPanel({
    super.key,
    required this.isOpen,
    required this.onClose,
    this.onShowMap,
    this.title = 'Itinerary',
    required this.totalDays,
    required this.days,
    this.widthFraction = 0.5,
  });

  @override
  State<ItineraryPanel> createState() => _ItineraryPanelState();
}

class _ItineraryPanelState extends State<ItineraryPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(1.0, 0.0),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutCubic));

  final Set<int> _expanded = {1};

  @override
  void initState() {
    super.initState();
    if (widget.isOpen) _ctrl.forward();
  }

  @override
  void didUpdateWidget(ItineraryPanel old) {
    super.didUpdateWidget(old);
    if (widget.isOpen && !old.isOpen) _ctrl.forward();
    if (!widget.isOpen && old.isOpen) _ctrl.reverse();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isOpen && _ctrl.isDismissed) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final panelW = constraints.maxWidth * widget.widthFraction;
        return SlideTransition(
          position: _slide,
          child: Container(
            width: panelW,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(-4, 0),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 16, 0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: widget.onClose,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.grey300),
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 16,
                            color: AppTheme.black87,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (widget.onShowMap != null)
                        GestureDetector(
                          onTap: widget.onShowMap,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.grey300),
                            ),
                            child: const Icon(
                              Icons.first_page,
                              size: 18,
                              color: AppTheme.black87,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          label: 'Ideas',
                          badge: '0 items',
                          trailing: Text(
                            'All',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const _AddPlaceholderCard(),
                        const SizedBox(height: 20),
                        _SectionHeader(
                          label: 'Itinerary',
                          badge: '${widget.totalDays} days',
                        ),
                        const SizedBox(height: 10),
                        ...List.generate(widget.totalDays, (i) {
                          final day = i + 1;
                          final data = widget.days
                              .where((d) => d.dayNumber == day)
                              .firstOrNull;
                          final isExpanded = _expanded.contains(day);
                          return _DayAccordion(
                            day: day,
                            label: data?.label ?? 'Day $day',
                            content: data?.content ?? '',
                            places: data?.places ?? [],
                            isExpanded: isExpanded,
                            onToggle: () => setState(() {
                              if (isExpanded) {
                                _expanded.remove(day);
                              } else {
                                _expanded.add(day);
                              }
                            }),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final String badge;
  final Widget? trailing;

  const _SectionHeader({required this.label, this.badge = '', this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          badge,
          style: TextStyle(fontSize: 13, color: AppTheme.grey500),
        ),
        const Spacer(),
        if (trailing case final t?) t,
      ],
    );
  }
}

class _AddPlaceholderCard extends StatelessWidget {
  const _AddPlaceholderCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      decoration: BoxDecoration(
        color: AppTheme.grey100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.grey200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add, size: 24, color: AppTheme.grey400),
          const SizedBox(height: 4),
          Text(
            'Add',
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.grey400,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayAccordion extends StatelessWidget {
  final int day;
  final String label;
  final String content;
  final List<String> places;
  final bool isExpanded;
  final VoidCallback onToggle;

  const _DayAccordion({
    required this.day,
    required this.label,
    required this.content,
    required this.places,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_down
                      : Icons.keyboard_arrow_right,
                  size: 20,
                  color: AppTheme.black87,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label.isNotEmpty ? label : 'Day $day',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isExpanded) ...[
          if (content.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(left: 24, bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.grey50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.grey200),
              ),
              child: Text(
                content,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textBody,
                  height: 1.55,
                ),
              ),
            ),
          ],
          if (places.isNotEmpty)
            ...places.map(
              (p) => Padding(
                padding: const EdgeInsets.only(left: 24, bottom: 6),
                child: Row(
                  children: [
                    Icon(Icons.place, size: 14, color: AppTheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      p,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 24, bottom: 8, top: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.grey300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 14, color: AppTheme.grey600),
                    const SizedBox(width: 4),
                    Text(
                      'Add',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.grey600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Divider(color: AppTheme.grey200, height: 1),
        ] else
          Divider(color: AppTheme.grey200, height: 1),
      ],
    );
  }
}
