import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/core/data/models/place_model.dart';

class PlaceDetailSlidePanel extends StatelessWidget {
  final PlaceModel place;
  final bool isOpen;
  final VoidCallback onClose;

  const PlaceDetailSlidePanel({
    super.key,
    required this.place,
    required this.isOpen,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: isOpen ? Offset.zero : const Offset(1, 0),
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
                      onPressed: onClose,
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
                          errorBuilder: (_, _, _) => Container(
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
}
