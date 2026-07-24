import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/trip/domain/entities/trip.dart';

class TripDropdown extends StatelessWidget {
  final List<Trip> trips;
  final String? selectedTripId;
  final void Function(String?) onChanged;

  const TripDropdown({
    super.key,
    required this.trips,
    required this.selectedTripId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // Chỉ dùng selectedTripId nếu nó thực sự có trong list trips
    // Tránh lỗi khi trips chưa load xong hoặc trip đã bị xóa
    final validValue =
        selectedTripId != null &&
            trips.any((t) => t.tripId == selectedTripId)
        ? selectedTripId
        : null;
    final selectedTitle = validValue == null
        ? null
        : trips.firstWhere((t) => t.tripId == validValue).title;

    return PopupMenuButton<String?>(
      tooltip: '',
      offset: const Offset(0, 44),
      elevation: 8,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 280),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppTheme.borderLight),
      ),
      onSelected: onChanged,
      itemBuilder: (context) => [
        const PopupMenuItem<String?>(
          enabled: false,
          height: 32,
          child: Text(
            'ADD TO TRIP',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: AppTheme.textMuted,
            ),
          ),
        ),
        const PopupMenuDivider(height: 1),
        _tripMenuItem(
          value: null,
          selected: validValue == null,
          leading: const Icon(
            Icons.not_interested_rounded,
            size: 16,
            color: AppTheme.grey500,
          ),
          label: 'No trip',
        ),
        ...trips.map(
          (t) => _tripMenuItem(
            value: t.tripId,
            selected: t.tripId == validValue,
            leading: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.map_rounded,
                size: 13,
                color: AppTheme.primary,
              ),
            ),
            label: t.title,
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: validValue == null
                ? AppTheme.borderDefault
                : AppTheme.primary.withValues(alpha: 0.4),
          ),
          borderRadius: BorderRadius.circular(20),
          color: validValue == null ? Colors.white : AppTheme.primary.withValues(alpha: 0.06),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              validValue == null ? Icons.add_rounded : Icons.map_rounded,
              size: 14,
              color: validValue == null ? AppTheme.grey500 : AppTheme.primary,
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                selectedTitle ?? 'Add to trip',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: validValue == null ? FontWeight.normal : FontWeight.w600,
                  color: validValue == null ? AppTheme.grey600 : AppTheme.primaryDark,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: AppTheme.grey500,
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String?> _tripMenuItem({
    required String? value,
    required bool selected,
    required Widget leading,
    required String label,
  }) {
    return PopupMenuItem<String?>(
      value: value,
      height: 44,
      child: Row(
        children: [
          leading,
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                color: selected ? AppTheme.primaryDark : AppTheme.textBody,
              ),
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 6),
            const Icon(Icons.check_rounded, size: 16, color: AppTheme.primary),
          ],
        ],
      ),
    );
  }
}
