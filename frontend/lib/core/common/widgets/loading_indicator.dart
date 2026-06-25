import 'package:flutter/material.dart';

/// Dùng chung ở chat cards, trip cards, tour cards
class NetworkImageWithFallback extends StatelessWidget {
  final String  url;
  final double? height;

  const NetworkImageWithFallback({super.key, required this.url, this.height});

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty || url.contains('placehold.co')) return _placeholder();
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: height,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : _skeleton(),
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() => Container(
        height: height,
        color: const Color(0xFFF0F0F0),
        child: const Center(
          child: Icon(Icons.image_outlined,
              color: Color(0xFFCCCCCC), size: 32),
        ),
      );

  Widget _skeleton() => Container(
        height: height,
        color: const Color(0xFFF0F0F0),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Color(0xFFCCCCCC)),
          ),
        ),
      );
}