import 'package:flutter/material.dart';
import 'package:frontend/features/place/data/models/place_model.dart';

// =====================================================
// PLACE OVERVIEW CARD
// Hiện khi: hover marker trên map / hover bold text trong chat
// =====================================================

class PlaceOverviewCard extends StatefulWidget {
  final PlaceModel place;
  final VoidCallback onTap;
  final VoidCallback? onClose;

  const PlaceOverviewCard({
    super.key,
    required this.place,
    required this.onTap,
    this.onClose,
  });

  @override
  State<PlaceOverviewCard> createState() => _PlaceOverviewCardState();
}

class _PlaceOverviewCardState extends State<PlaceOverviewCard> {
  bool _saved = false;
  int _currentPhoto = 0;
  bool _showArrows = false; // Hiện mũi tên khi hover vào vùng ảnh
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _prevPhoto(int total) {
    if (_currentPhoto > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  void _nextPhoto(int total) {
    if (_currentPhoto < total - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;
    final photos = place.photoUrls.isNotEmpty
        ? place.photoUrls
        : ['https://placehold.co/400x300'];

    final String reviewStr = place.reviewCount >= 1000
        ? '(${(place.reviewCount / 1000).toStringAsFixed(0)}k)'
        : '(${place.reviewCount})';

    return MouseRegion(
      // Đổi cursor thành pointer khi hover vào card
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 280,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Ảnh slideshow với hover arrows ──────────────
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                child: MouseRegion(
                  onEnter: (_) => setState(() => _showArrows = true),
                  onExit: (_) => setState(() => _showArrows = false),
                  child: SizedBox(
                    height: 180,
                    child: Stack(
                      children: [
                        // PageView ảnh
                        PageView.builder(
                          controller: _pageController,
                          itemCount: photos.length,
                          onPageChanged: (i) =>
                              setState(() => _currentPhoto = i),
                          itemBuilder: (_, i) => Image.network(
                            photos[i],
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorBuilder: (_, __, ___) => Container(
                              color: Colors.grey.shade200,
                              child: const Icon(
                                Icons.image,
                                color: Colors.grey,
                                size: 40,
                              ),
                            ),
                          ),
                        ),

                        // Mũi tên TRÁI — chỉ hiện khi hover + không phải ảnh đầu
                        if (_showArrows && _currentPhoto > 0)
                          Positioned(
                            left: 8,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: _ArrowBtn(
                                icon: Icons.chevron_left,
                                onTap: () => _prevPhoto(photos.length),
                              ),
                            ),
                          ),

                        // Mũi tên PHẢI — chỉ hiện khi hover + không phải ảnh cuối
                        if (_showArrows && _currentPhoto < photos.length - 1)
                          Positioned(
                            right: 8,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: _ArrowBtn(
                                icon: Icons.chevron_right,
                                onTap: () => _nextPhoto(photos.length),
                              ),
                            ),
                          ),

                        // Dot indicator phía dưới
                        if (photos.length > 1)
                          Positioned(
                            bottom: 10,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(photos.length, (i) {
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  width: _currentPhoto == i ? 18 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _currentPhoto == i
                                        ? Colors.white
                                        : Colors.white54,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                );
                              }),
                            ),
                          ),

                        // Save + Added góc trên phải
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Row(
                            children: [
                              _OverlayBtn(
                                icon: _saved
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                iconColor: _saved
                                    ? Colors.redAccent
                                    : Colors.white,
                                onTap: () => setState(() => _saved = !_saved),
                              ),
                              const SizedBox(width: 6),
                              _OverlayBtn(
                                icon: Icons.add,
                                iconColor: Colors.white,
                                onTap: () {},
                              ),
                            ],
                          ),
                        ),

                        // Info icon góc dưới phải
                        Positioned(
                          bottom: 10,
                          right: 10,
                          child: _OverlayBtn(
                            icon: Icons.info_outline,
                            iconColor: Colors.white70,
                            size: 14,
                            onTap: widget.onTap,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Thông tin ──────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tên + rating
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            place.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.star, size: 14, color: Colors.black87),
                        const SizedBox(width: 3),
                        Text(
                          "${place.rating} $reviewStr",
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Category với icon đặc trưng
                    Row(
                      children: [
                        Icon(
                          _categoryIcon(place.category),
                          size: 13,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          place.category,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),

                    // City
                    Text(
                      place.city,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),

                    // Description (chỉ hiện khi có data)
                    if (place.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        place.description,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],

                    // Saved by X people
                    if (place.mentionCount > 0) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.favorite,
                            size: 13,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            "Saved by ${place.mentionCount} people",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Icon theo category ──────────────────────────────

IconData _categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('restaurant') || c.contains('food') || c.contains('dining')) {
    return Icons.restaurant;
  }
  if (c.contains('cafe') || c.contains('coffee') || c.contains('bakery')) {
    return Icons.local_cafe;
  }
  if (c.contains('bar') || c.contains('pub') || c.contains('night')) {
    return Icons.local_bar;
  }
  if (c.contains('hotel') || c.contains('lodging') || c.contains('resort')) {
    return Icons.hotel;
  }
  if (c.contains('museum') || c.contains('gallery') || c.contains('art')) {
    return Icons.museum;
  }
  if (c.contains('park') || c.contains('garden') || c.contains('nature')) {
    return Icons.park;
  }
  if (c.contains('beach') || c.contains('coast')) {
    return Icons.beach_access;
  }
  if (c.contains('temple') ||
      c.contains('church') ||
      c.contains('pagoda') ||
      c.contains('shrine') ||
      c.contains('mosque')) {
    return Icons.temple_buddhist;
  }
  if (c.contains('shopping') || c.contains('mall') || c.contains('market')) {
    return Icons.shopping_bag;
  }
  if (c.contains('airport') || c.contains('transport')) {
    return Icons.flight;
  }
  if (c.contains('hospital') || c.contains('pharmacy')) {
    return Icons.local_hospital;
  }
  if (c.contains('spa') || c.contains('wellness')) {
    return Icons.spa;
  }
  if (c.contains('attraction') ||
      c.contains('landmark') ||
      c.contains('tourist')) {
    return Icons.photo_camera;
  }
  return Icons.place;
}

// ── Shared small widgets ────────────────────────────

class _ArrowBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ArrowBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.88),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 6),
          ],
        ),
        child: Icon(icon, size: 20, color: Colors.black87),
      ),
    );
  }
}

class _OverlayBtn extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final double size;
  final VoidCallback onTap;

  const _OverlayBtn({
    required this.icon,
    required this.iconColor,
    required this.onTap,
    this.size = 17,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.38),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.25), width: 0.5),
        ),
        child: Icon(icon, color: iconColor, size: size),
      ),
    );
  }
}

// =====================================================
// PLACE OVERVIEW ANCHOR
// Wrap bất kỳ widget nào để hover → hiện PlaceOverviewCard
// Tự tính toán vị trí trên/dưới dựa theo vị trí trong màn hình
// =====================================================

class PlaceOverviewAnchor extends StatefulWidget {
  final PlaceModel place;
  final VoidCallback onOpenDetail;
  final Widget child;

  const PlaceOverviewAnchor({
    super.key,
    required this.place,
    required this.onOpenDetail,
    required this.child,
  });

  @override
  State<PlaceOverviewAnchor> createState() => _PlaceOverviewAnchorState();
}

class _PlaceOverviewAnchorState extends State<PlaceOverviewAnchor> {
  OverlayEntry? _entry;
  final _link = LayerLink();
  bool _cardHovered = false;
  bool _anchorHovered = false;

  // Tính xem nên hiện card ở trên hay dưới anchor
  bool _shouldShowAbove() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return false;
    final pos = box.localToGlobal(Offset.zero);
    final screenHeight = MediaQuery.of(context).size.height;
    // Nếu anchor nằm trong nửa dưới màn hình → hiện card phía trên
    return pos.dy > screenHeight * 0.55;
  }

  void _showCard() {
    if (_entry != null) return;
    final showAbove = _shouldShowAbove();
    _entry = OverlayEntry(builder: (_) => _buildOverlay(showAbove));
    Overlay.of(context).insert(_entry!);
  }

  void _hideCard() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (!_anchorHovered && !_cardHovered) {
        _entry?.remove();
        _entry = null;
      }
    });
  }

  Widget _buildOverlay(bool showAbove) {
    const double cardW = 280;
    // estimatedCardH dùng để offset lên trên khi hiện above
    const double estimatedCardH = 320;

    return UnconstrainedBox(
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        offset: showAbove
            ? const Offset(-cardW / 2, -estimatedCardH - 8)
            : const Offset(-cardW / 2, 28),
        child: MouseRegion(
          onEnter: (_) => _cardHovered = true,
          onExit: (_) {
            _cardHovered = false;
            _hideCard();
          },
          child: Material(
            color: Colors.transparent,
            child: PlaceOverviewCard(
              place: widget.place,
              onTap: () {
                _entry?.remove();
                _entry = null;
                widget.onOpenDetail();
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _entry?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          _anchorHovered = true;
          _showCard();
        },
        onExit: (_) {
          _anchorHovered = false;
          _hideCard();
        },
        child: GestureDetector(onTap: widget.onOpenDetail, child: widget.child),
      ),
    );
  }
}
