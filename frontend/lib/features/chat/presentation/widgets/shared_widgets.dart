import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/place/data/models/place_model.dart';
import 'package:frontend/features/place/presentation/widgets/place_overview.dart';

// =====================================================
// SHARED HELPERS
// =====================================================

class NetworkImageWithFallback extends StatelessWidget {
  final String url;
  final double? height;
  const NetworkImageWithFallback({super.key, required this.url, required this.height});

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty || url.contains('placehold.co')) return _placeholder();
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: height,
      loadingBuilder: (ctx, child, progress) =>
          progress == null ? child : _skeleton(),
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() => Container(
    height: height,
    color: AppColors.light.inputBg,
    child: Center(child: Icon(Icons.image_outlined, color: AppColors.light.cardBorder, size: 32)),
  );

  Widget _skeleton() => Container(
    height: height,
    color: AppColors.light.inputBg,
    child: Center(
      child: SizedBox(
        width: 24, height: 24,
        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.light.cardBorder),
      ),
    ),
  );
}

class OverlayIconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? iconColor;
  final double size;
  final VoidCallback onTap;

  const OverlayIconBtn({
    super.key,
    required this.icon,
    required this.color,
    required this.onTap,
    this.iconColor,
    this.size = 17,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.35),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.15), width: 0.5),
        ),
        child: Icon(icon, color: iconColor ?? color, size: size),
      ),
    );
  }
}

IconData categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('restaurant') || c.contains('food') || c.contains('dining')) return Icons.restaurant;
  if (c.contains('cafe') || c.contains('coffee') || c.contains('bakery'))     return Icons.local_cafe;
  if (c.contains('bar') || c.contains('pub'))                                  return Icons.local_bar;
  if (c.contains('hotel') || c.contains('lodging') || c.contains('resort'))   return Icons.hotel;
  if (c.contains('museum') || c.contains('gallery'))                           return Icons.museum;
  if (c.contains('park') || c.contains('garden'))                              return Icons.park;
  if (c.contains('beach'))                                                      return Icons.beach_access;
  if (c.contains('temple') || c.contains('church') || c.contains('pagoda'))   return Icons.temple_buddhist;
  if (c.contains('shopping') || c.contains('mall') || c.contains('market'))   return Icons.shopping_bag;
  if (c.contains('attraction') || c.contains('landmark'))                      return Icons.photo_camera;
  if (c.contains('spa') || c.contains('wellness'))                             return Icons.spa;
  return Icons.place;
}

class SimpleMarkdownText extends StatelessWidget {
  final String text;
  final Map<String, PlaceModel> placesMap;
  final void Function(PlaceModel)? onTapPlace;

  const SimpleMarkdownText({
    super.key,
    required this.text,
    this.placesMap = const {},
    this.onTapPlace,
  });

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        if (line.isEmpty) return const SizedBox(height: 6);
        if (line.startsWith('### '))
          return Padding(
            padding: const EdgeInsets.only(bottom: 4, top: 8),
            child: Text(line.substring(4),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF111111))),
          );
        if (line.startsWith('## '))
          return Padding(
            padding: const EdgeInsets.only(bottom: 6, top: 10),
            child: Text(line.substring(3),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF111111))),
          );
        if (line.startsWith('# '))
          return Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Text(line.substring(2),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF111111))),
          );
        if (line.trimLeft().startsWith('- ')) {
          final content = line.trimLeft().substring(2);
          return Padding(
            padding: const EdgeInsets.only(bottom: 4, left: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('• ', style: TextStyle(fontSize: 15, color: Color(0xFF444444))),
              Expanded(child: _buildInlineWidgets(content)),
            ]),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _buildInlineWidgets(line),
        );
      }).toList(),
    );
  }

  Widget _buildInlineWidgets(String line) {
    const TextStyle base = TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Color(0xFF222222), height: 1.6);
    const TextStyle bold = TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF111111), height: 1.6);

    final regex = RegExp(r'\*\*(.+?)\*\*');
    final matches = regex.allMatches(line).toList();
    if (matches.isEmpty) return Text(line, style: base);

    final widgets = <InlineSpan>[];
    int lastEnd = 0;

    for (final match in matches) {
      if (match.start > lastEnd) {
        widgets.add(TextSpan(text: line.substring(lastEnd, match.start), style: base));
      }
      final boldText = match.group(1)!;
      final placeKey = boldText.toLowerCase();
      final matchedPlace = placesMap[placeKey] ??
          placesMap.entries
              .where((e) => e.key.contains(placeKey) || placeKey.contains(e.key))
              .map((e) => e.value)
              .firstOrNull;

      if (matchedPlace != null && onTapPlace != null) {
        widgets.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: PlaceOverviewAnchor(
            place: matchedPlace,
            onOpenDetail: () => onTapPlace!(matchedPlace),
            child: Text(boldText,
                style: bold.copyWith(
                  decoration: TextDecoration.underline,
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationColor: AppTheme.primary.withOpacity(0.5),
                  color: AppTheme.primary,
                )),
          ),
        ));
      } else {
        widgets.add(TextSpan(text: boldText, style: bold));
      }
      lastEnd = match.end;
    }

    if (lastEnd < line.length) {
      widgets.add(TextSpan(text: line.substring(lastEnd), style: base));
    }
    return RichText(text: TextSpan(children: widgets));
  }
}