// lib/features/map/presentation/utils/marker_generator.dart

import 'dart:ui' as dart_ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import '../../domain/entities/map_item.dart';

class MarkerGenerator {
  /// Hàm tạo Marker Pill (icon + price + name) với độ phân giải cao
  static Future<BitmapDescriptor> createCustomMarker(
    MapItem item, {
    required bool isSelected,
  }) async {
    const double dpr = 4.0; // device pixel ratio → sắc nét hơn
    const double hDp = 32.0; // chiều cao pill (dp)
    const double hPx = hDp * dpr;
    const double rPx = hPx / 2;
    const double padPx = 14.0 * dpr;
    const double gapPx = 6.0 * dpr;

    // Màu sắc
    final Color bg = isSelected ? AppTheme.markerSelectedBg : Colors.white;
    final Color fgName = isSelected ? Colors.white : AppTheme.textPrimary;
    final Color fgPrice = isSelected ? AppTheme.markerPriceSelected : AppTheme.markerPriceMuted;
    final Color borderCol = AppTheme.markerNormalBorder;
    final Color shadowCol = Colors.black.withValues(alpha: isSelected ? 0.45 : 0.18);

    // Text content
    final String icon = item.categoryIcon;
    final String price = item.priceTag;
    final String name = item.title.length > 18
        ? '${item.title.substring(0, 16)}…'
        : item.title;

    // Build TextPainters
    TextPainter buildTp(String t, double szDp, FontWeight fw, Color col) {
      return TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontSize: szDp * dpr,
            fontWeight: fw,
            color: col,
            height: 1.0,
            letterSpacing: 0.2,
          ),
        ),
        textDirection: dart_ui.TextDirection.ltr,
      )..layout();
    }

    final iconTp = buildTp(icon, 10, FontWeight.w700, fgPrice);
    final priceTp = buildTp(price, 9, FontWeight.w800, fgPrice);
    final nameTp = buildTp(name, 11, FontWeight.w700, fgName);

    // Canvas size
    final double totalTextW = iconTp.width + gapPx + priceTp.width + gapPx + nameTp.width;
    final double wPx = padPx * 2 + totalTextW;

    // Extra space for shadow bleed
    const double bleed = 10.0;
    final double canvasW = wPx + bleed * 2;
    final double canvasH = hPx + bleed * 2;

    final rec = dart_ui.PictureRecorder();
    final cvs = Canvas(rec, Rect.fromLTWH(0, 0, canvasW, canvasH));

    // Offset everything by bleed so shadow is not clipped
    cvs.translate(bleed, bleed);

    // Shadow
    cvs.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, isSelected ? 3 : 2, wPx, hPx),
        Radius.circular(rPx),
      ),
      Paint()
        ..color = shadowCol
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, isSelected ? 10.0 : 5.0),
    );

    // Pill background
    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, wPx, hPx),
      Radius.circular(rPx),
    );
    cvs.drawRRect(pillRect, Paint()..color = bg);

    // Border (unselected only)
    if (!isSelected) {
      cvs.drawRRect(
        pillRect,
        Paint()
          ..color = borderCol
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 * dpr,
      );
    }

    // Paint text left → right
    double x = padPx;
    iconTp.paint(cvs, Offset(x, (hPx - iconTp.height) / 2));
    x += iconTp.width + gapPx;
    priceTp.paint(cvs, Offset(x, (hPx - priceTp.height) / 2));
    x += priceTp.width + gapPx;
    nameTp.paint(cvs, Offset(x, (hPx - nameTp.height) / 2));

    final img = await rec.endRecording().toImage(canvasW.ceil(), canvasH.ceil());
    final data = await img.toByteData(format: dart_ui.ImageByteFormat.png);

    return BitmapDescriptor.fromBytes(
      data!.buffer.asUint8List(),
      size: Size(canvasW / dpr, canvasH / dpr),
    );
  }
}