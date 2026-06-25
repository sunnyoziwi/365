import 'package:flutter/material.dart';

/// Nút icon overlay trên ảnh — dùng ở grid card và row card
class OverlayIconButton extends StatelessWidget {
  final IconData  icon;
  final Color     color;
  final Color?    iconColor;
  final double    size;
  final VoidCallback onTap;

  const OverlayIconButton({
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
          color: Colors.black.withOpacity(0.4),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 0.5,
          ),
        ),
        child: Icon(icon, color: iconColor ?? color, size: size),
      ),
    );
  }
}