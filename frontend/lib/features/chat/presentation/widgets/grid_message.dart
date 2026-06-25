import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/place/data/models/place_model.dart';
import 'package:frontend/features/chat/presentation/widgets/shared_widgets.dart';

// =====================================================
// GRID MESSAGE
// =====================================================

class GridMessage extends StatelessWidget {
  final String text;
  final List<PlaceModel> places;
  final void Function(PlaceModel) onTapPlace;

  const GridMessage({
    super.key,
    required this.text,
    required this.places,
    required this.onTapPlace,
  });

  @override
  Widget build(BuildContext context) {
    final Map<String, PlaceModel> placesMap = {
      for (final p in places) p.name.toLowerCase(): p,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (text.isNotEmpty)
          SimpleMarkdownText(
              text: text, placesMap: placesMap, onTapPlace: onTapPlace),
        if (places.isNotEmpty) ...[
          const SizedBox(height: 16),
          _GridScrollRow(places: places, onTapPlace: onTapPlace),
        ],
      ],
    );
  }
}

// =====================================================
// GRID SCROLL ROW
// =====================================================

class _GridScrollRow extends StatefulWidget {
  final List<PlaceModel> places;
  final void Function(PlaceModel) onTapPlace;

  const _GridScrollRow({required this.places, required this.onTapPlace});

  @override
  State<_GridScrollRow> createState() => _GridScrollRowState();
}

class _GridScrollRowState extends State<_GridScrollRow> {
  final ScrollController _sc = ScrollController();
  bool _canLeft = false;
  bool _canRight = true;

  @override
  void initState() {
    super.initState();
    _sc.addListener(() {
      setState(() {
        _canLeft  = _sc.offset > 8;
        _canRight = _sc.offset < _sc.position.maxScrollExtent - 8;
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_sc.hasClients) {
        setState(() => _canRight = _sc.position.maxScrollExtent > 0);
      }
    });
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  void _scroll(double delta) {
    _sc.animateTo(
      (_sc.offset + delta).clamp(0, _sc.position.maxScrollExtent),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SizedBox(
          height: 260,
          child: ListView.builder(
            controller: _sc,
            scrollDirection: Axis.horizontal,
            itemCount: widget.places.length,
            itemBuilder: (context, i) => Padding(
              padding: EdgeInsets.only(
                  right: i < widget.places.length - 1 ? 14 : 0),
              child: _GridPlaceCard(
                place: widget.places[i],
                onTap: () => widget.onTapPlace(widget.places[i]),
              ),
            ),
          ),
        ),
        if (_canLeft)
          Positioned(
            left: 4, top: 0, bottom: 0,
            child: Center(
              child: _ScrollArrowBtn(
                icon: Icons.chevron_left,
                onTap: () => _scroll(-180),
              ),
            ),
          ),
        if (_canRight)
          Positioned(
            right: 4, top: 0, bottom: 0,
            child: Center(
              child: _ScrollArrowBtn(
                icon: Icons.chevron_right,
                onTap: () => _scroll(180),
              ),
            ),
          ),
      ],
    );
  }
}

class _ScrollArrowBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ScrollArrowBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34, height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Icon(icon, size: 20, color: const Color(0xFF111111)),
      ),
    );
  }
}

// =====================================================
// GRID PLACE CARD
// =====================================================

class _GridPlaceCard extends StatefulWidget {
  final PlaceModel place;
  final VoidCallback onTap;

  const _GridPlaceCard({required this.place, required this.onTap});

  @override
  State<_GridPlaceCard> createState() => _GridPlaceCardState();
}

class _GridPlaceCardState extends State<_GridPlaceCard> {
  bool _saved = false;
  bool _hovered = false;

  String _shortCategory(String category) {
    final parts = category.split(' ');
    return parts.length > 1 ? parts.last : category;
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final img = place.photoUrls.isNotEmpty
        ? place.photoUrls[0]
        : 'https://placehold.co/400';
    final String shortCat = _shortCategory(place.category);
    final String reviewStr = place.reviewCount >= 1000
        ? '(${(place.reviewCount / 1000).toStringAsFixed(1)}k)'
        : '(${place.reviewCount})';

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
          width: 180,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Image ──────────────────────────────────
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      NetworkImageWithFallback(url: img, height: null),

                      // Gradient bottom overlay
                      Positioned(
                        bottom: 0, left: 0, right: 0,
                        child: Container(
                          height: 60,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withOpacity(0.4),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Save + Add buttons
                      Positioned(
                        top: 8, right: 8,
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

                      // Info button
                      Positioned(
                        bottom: 8, right: 8,
                        child: OverlayIconBtn(
                          icon: Icons.info_outline,
                          iconColor: Colors.white70,
                          size: 14,
                          onTap: widget.onTap,
                          color: Colors.black.withOpacity(0.4),
                        ),
                      ),

                      // Rating badge bottom-left
                      if (place.rating > 0)
                        Positioned(
                          bottom: 8, left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.star_rounded,
                                    size: 11, color: AppTheme.accent),
                                const SizedBox(width: 3),
                                Text(
                                  '${place.rating} $reviewStr',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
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

              const SizedBox(height: 9),

              // ── Name ───────────────────────────────────
              Text(
                place.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: Color(0xFF111111),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),

              // ── Category ───────────────────────────────
              Row(children: [
                Icon(categoryIcon(shortCat),
                    size: 12, color: Colors.grey.shade500),
                const SizedBox(width: 4),
                Text(
                  shortCat,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade500,
                  ),
                ),
                if (place.price != '0') ...[
                  Text(
                    '  ·  ',
                    style: TextStyle(color: Colors.grey.shade400),
                  ),
                  Text(
                    '\$${place.price}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 3),

              // ── Mentioned by ───────────────────────────
              if (place.mentionCount > 0)
                Row(children: [
                  Icon(Icons.favorite,
                      size: 11, color: AppTheme.primary.withOpacity(0.7)),
                  const SizedBox(width: 4),
                  Text(
                    'Saved by ${place.mentionCount}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}