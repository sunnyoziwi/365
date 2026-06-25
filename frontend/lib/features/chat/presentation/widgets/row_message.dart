import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/place/data/models/place_model.dart';
import 'package:frontend/features/chat/presentation/widgets/shared_widgets.dart';

// =====================================================
// ROW MESSAGE
// =====================================================

class RowMessage extends StatelessWidget {
  final String text;
  final List<PlaceModel> places;
  final void Function(PlaceModel) onTapPlace;
  final void Function(PlaceModel) onHoverPlace;

  const RowMessage({
    super.key,
    required this.text,
    required this.places,
    required this.onTapPlace,
    required this.onHoverPlace,
  });

  @override
  Widget build(BuildContext context) {
    final Map<String, PlaceModel> placesMap = {
      for (final p in places) p.name.toLowerCase(): p,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (text.isNotEmpty) ...[
          SimpleMarkdownText(text: text, placesMap: placesMap, onTapPlace: onTapPlace),
          const SizedBox(height: 16),
        ],
        ...places.asMap().entries.map((entry) {
          final i = entry.key;
          final place = entry.value;
          return Column(
            children: [
              if (i > 0) Divider(color: Colors.grey.shade100, thickness: 1, height: 24),
              _RowPlaceCard(
                place: place,
                onTap: () => onTapPlace(place),
                onHover: () => onHoverPlace(place),
              ),
            ],
          );
        }),
      ],
    );
  }
}

// =====================================================
// ROW PLACE CARD
// =====================================================

class _RowPlaceCard extends StatefulWidget {
  final PlaceModel place;
  final VoidCallback onTap;
  final VoidCallback? onHover;

  const _RowPlaceCard({required this.place, required this.onTap, this.onHover});

  @override
  State<_RowPlaceCard> createState() => _RowPlaceCardState();
}

class _RowPlaceCardState extends State<_RowPlaceCard> {
  bool _saved = false;
  bool _imgHovered = false;
  int _currentPhoto = 0;
  late final PageController _pageCtrl;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _prev() {
    if (_currentPhoto > 0) {
      _pageCtrl.previousPage(
          duration: const Duration(milliseconds: 220), curve: Curves.easeInOut);
    }
  }

  void _next(int total) {
    if (_currentPhoto < total - 1) {
      _pageCtrl.nextPage(
          duration: const Duration(milliseconds: 220), curve: Curves.easeInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final photos =
        place.photoUrls.isNotEmpty ? place.photoUrls : ['https://placehold.co/400'];
    final String reviewStr = place.reviewCount >= 1000
        ? '(${(place.reviewCount / 1000).toStringAsFixed(1)}k)'
        : '(${place.reviewCount})';

    return MouseRegion(
      onEnter: (_) => widget.onHover?.call(),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Left: info ──────────────────────────────
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category · Price
                      Row(children: [
                        Icon(categoryIcon(place.category),
                            size: 13, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          '${place.category}  ·  \$${place.price}',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade500),
                        ),
                      ]),
                      const SizedBox(height: 7),

                      // Name
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        onEnter: (_) => widget.onHover?.call(),
                        child: Text(
                          place.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: Color(0xFF111111),
                            height: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Rating
                      Row(children: [
                        Icon(Icons.star_rounded,
                            size: 14, color: AppTheme.accent),
                        const SizedBox(width: 3),
                        Text(
                          '${place.rating}  $reviewStr',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF444444)),
                        ),
                      ]),
                      const SizedBox(height: 10),

                      // Description
                      if (place.description.isNotEmpty)
                        Text(
                          place.description,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF444444),
                              height: 1.6),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 12),

                      // Mentioned by
                      if (place.mentionCount > 0)
                        Row(children: [
                          SizedBox(
                            width: 28,
                            height: 20,
                            child: Stack(children: [
                              Positioned(
                                left: 0,
                                child: CircleAvatar(
                                  radius: 10,
                                  backgroundColor: Colors.red.shade300,
                                  child: const Icon(Icons.person,
                                      size: 11, color: Colors.white),
                                ),
                              ),
                              Positioned(
                                left: 12,
                                child: CircleAvatar(
                                  radius: 10,
                                  backgroundColor: AppTheme.primaryLight,
                                  child: const Icon(Icons.person,
                                      size: 11, color: Colors.white),
                                ),
                              ),
                            ]),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Mentioned by ${place.mentionCount} people',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade500),
                          ),
                        ]),
                    ],
                  ),
                ),
              ),

              // ── Right: image gallery ─────────────────────
              Expanded(
                flex: 4,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  child: MouseRegion(
                    onEnter: (_) => setState(() => _imgHovered = true),
                    onExit: (_) => setState(() => _imgHovered = false),
                    child: SizedBox(
                      height: 220,
                      child: Stack(
                        children: [
                          PageView.builder(
                            controller: _pageCtrl,
                            itemCount: photos.length,
                            onPageChanged: (i) =>
                                setState(() => _currentPhoto = i),
                            itemBuilder: (_, i) => Stack(
                              fit: StackFit.expand,
                              children: [
                                NetworkImageWithFallback(
                                    url: photos[i], height: 220),
                                // Right-edge dark fade
                                Positioned(
                                  top: 0, bottom: 0, right: 0,
                                  child: Container(
                                    width: 16,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withOpacity(0.4),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Prev arrow
                          if (_imgHovered && _currentPhoto > 0)
                            Positioned(
                              left: 6, top: 0, bottom: 0,
                              child: Center(
                                child: _ImgArrowBtn(
                                  icon: Icons.chevron_left,
                                  onTap: _prev,
                                ),
                              ),
                            ),

                          // Next arrow
                          if (_imgHovered && _currentPhoto < photos.length - 1)
                            Positioned(
                              right: 6, top: 0, bottom: 0,
                              child: Center(
                                child: _ImgArrowBtn(
                                  icon: Icons.chevron_right,
                                  onTap: () => _next(photos.length),
                                ),
                              ),
                            ),

                          // Dot indicators
                          if (photos.length > 1)
                            Positioned(
                              bottom: 8, left: 0, right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  photos.length,
                                  (i) => AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    margin: const EdgeInsets.symmetric(horizontal: 2),
                                    width: _currentPhoto == i ? 14 : 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: _currentPhoto == i
                                          ? Colors.white
                                          : Colors.white54,
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          // Save + Add buttons
                          Positioned(
                            top: 10, right: 10,
                            child: Row(children: [
                              OverlayIconBtn(
                                icon: _saved
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: _saved
                                    ? Colors.redAccent
                                    : Colors.white,
                                onTap: () =>
                                    setState(() => _saved = !_saved),
                              ),
                              const SizedBox(width: 4),
                              OverlayIconBtn(
                                icon: Icons.add,
                                color: Colors.white,
                                onTap: () {},
                              ),
                            ]),
                          ),
                        ],
                      ),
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

class _ImgArrowBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ImgArrowBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30, height: 30,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 6),
          ],
        ),
        child: Icon(icon, size: 18, color: Colors.black87),
      ),
    );
  }
}