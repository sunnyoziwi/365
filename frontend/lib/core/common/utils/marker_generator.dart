// lib/core/common/utils/marker_generator.dart

import 'dart:ui' as dart_ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/core/common/widgets/category_icon.dart';
import 'package:frontend/core/domain/entities/map_item.dart';

/// Bitmap marker kèm điểm neo (fraction 0..1) để ghim đúng mũi pin
/// vào toạ độ lat/lng — cần thiết vì canvas không đối xứng (glyph + nhãn tên).
class MarkerVisual {
  final BitmapDescriptor icon;
  final Offset anchor;
  const MarkerVisual(this.icon, this.anchor);
}

class MarkerGenerator {
  static const double _dpr = 4.0; // device pixel ratio → sắc nét hơn
  static const double _bleed = 10.0; // chừa chỗ cho đổ bóng không bị cắt

  static String _shortTitle(String title) =>
      title.length > 22 ? '${title.substring(0, 20)}…' : title;

  /// Marker cho 1 địa điểm: pin tròn đuôi nhọn + icon category, kèm tên bên phải.
  /// Không hiện giá — chỉ logo (icon) + tên.
  static Future<MarkerVisual> createSingleMarker(
    MapItem item, {
    required bool isSelected,
  }) {
    return _createIconPin(item, isSelected: isSelected);
  }

  /// Marker cụm (vòng tròn trắng + số lượng) khi nhiều điểm gần nhau lúc zoom xa.
  static Future<MarkerVisual> createClusterMarker(int count) async {
    const double dpr = _dpr;
    final double dDp = count >= 100 ? 44.0 : (count >= 10 ? 38.0 : 32.0);
    final double dPx = dDp * dpr;
    final double rPx = dPx / 2;
    final double canvasSize = dPx + _bleed * 2;

    final rec = dart_ui.PictureRecorder();
    final cvs = Canvas(rec, Rect.fromLTWH(0, 0, canvasSize, canvasSize));
    cvs.translate(_bleed, _bleed);

    final center = Offset(rPx, rPx);

    cvs.drawCircle(
      center + const Offset(0, 2),
      rPx,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
    );

    cvs.drawCircle(center, rPx, Paint()..color = Colors.white);
    cvs.drawCircle(
      center,
      rPx,
      Paint()
        ..color = AppTheme.markerNormalBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * dpr,
    );

    final countTp = TextPainter(
      text: TextSpan(
        text: '$count',
        style: TextStyle(
          fontSize: 13 * dpr,
          fontWeight: FontWeight.w800,
          color: AppTheme.textPrimary,
          height: 1.0,
        ),
      ),
      textDirection: dart_ui.TextDirection.ltr,
    )..layout();
    countTp.paint(cvs, center - Offset(countTp.width / 2, countTp.height / 2));

    final img = await rec
        .endRecording()
        .toImage(canvasSize.ceil(), canvasSize.ceil());
    final data = await img.toByteData(format: dart_ui.ImageByteFormat.png);

    return MarkerVisual(
      BitmapDescriptor.bytes(
        data!.buffer.asUint8List(),
        imagePixelRatio: dpr,
      ),
      const Offset(0.5, 0.5),
    );
  }

  // ---------------------------------------------------------------------
  // Pin tròn đuôi nhọn + icon category (khách sạn, tham quan, chùa, …)
  // ---------------------------------------------------------------------
  static Future<MarkerVisual> _createIconPin(
    MapItem item, {
    required bool isSelected,
  }) {
    const double dpr = _dpr;
    final double rPx = (isSelected ? 17.0 : 15.0) * dpr;
    final double tailPx = rPx * 0.85;
    final double glyphWPx = rPx * 2;
    final double glyphHPx = rPx * 2 + tailPx;

    final Color bg = isSelected ? AppTheme.markerSelectedBg : Colors.white;
    final Color fg = isSelected ? Colors.white : AppTheme.textBody;
    final Color borderCol = AppTheme.markerNormalBorder;

    return _composeGlyphWithLabel(
      label: _shortTitle(item.title),
      glyphWPx: glyphWPx,
      glyphHPx: glyphHPx,
      anchorXPx: glyphWPx / 2,
      anchorYPx: glyphHPx,
      drawGlyph: (cvs) {
        final cx = rPx, cy = rPx;
        final circle = Path()
          ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: rPx));
        final tailW = rPx * 0.8;
        final tail = Path()
          ..moveTo(cx - tailW / 2, cy + rPx * 0.55)
          ..lineTo(cx, cy + rPx + tailPx)
          ..lineTo(cx + tailW / 2, cy + rPx * 0.55)
          ..close();
        final pinPath = Path.combine(PathOperation.union, circle, tail);

        cvs.drawPath(
          pinPath.shift(Offset(0, isSelected ? 3 : 2)),
          Paint()
            ..color = Colors.black.withValues(alpha: isSelected ? 0.4 : 0.2)
            ..maskFilter =
                MaskFilter.blur(BlurStyle.normal, isSelected ? 8.0 : 4.0),
        );

        cvs.drawPath(pinPath, Paint()..color = bg);
        if (!isSelected) {
          cvs.drawPath(
            pinPath,
            Paint()
              ..color = borderCol
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5 * dpr,
          );
        }

        final iconData = categoryIcon(item.categoryIcon);
        final iconTp = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(iconData.codePoint),
            style: TextStyle(
              fontSize: rPx * 0.9,
              fontFamily: iconData.fontFamily,
              package: iconData.fontPackage,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
          textDirection: dart_ui.TextDirection.ltr,
        )..layout();
        iconTp.paint(
          cvs,
          Offset(cx - iconTp.width / 2, cy - iconTp.height / 2),
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // Ghép pin với nhãn tên bên phải, có viền trắng (halo) để đọc được trên
  // mọi nền bản đồ. Trả về bitmap + anchor đúng vị trí.
  // ---------------------------------------------------------------------
  static Future<MarkerVisual> _composeGlyphWithLabel({
    required String label,
    required double glyphWPx,
    required double glyphHPx,
    required double anchorXPx,
    required double anchorYPx,
    required void Function(Canvas canvas) drawGlyph,
  }) async {
    const double dpr = _dpr;
    const double labelFontDp = 12.0;
    const double gapDp = 8.0;
    const double haloWidthDp = 3.0;

    final fillStyle = TextStyle(
      fontSize: labelFontDp * dpr,
      fontWeight: FontWeight.w800,
      color: AppTheme.textPrimary,
      height: 1.0,
    );
    final haloStyle = TextStyle(
      fontSize: labelFontDp * dpr,
      fontWeight: FontWeight.w800,
      height: 1.0,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = haloWidthDp * dpr
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );

    final labelTp = TextPainter(
      text: TextSpan(text: label, style: fillStyle),
      textDirection: dart_ui.TextDirection.ltr,
    )..layout();
    final haloTp = TextPainter(
      text: TextSpan(text: label, style: haloStyle),
      textDirection: dart_ui.TextDirection.ltr,
    )..layout();

    final double gapPx = gapDp * dpr;
    final double contentH =
        glyphHPx > labelTp.height ? glyphHPx : labelTp.height;
    final double canvasW = glyphWPx + gapPx + labelTp.width + _bleed * 2;
    final double canvasH = contentH + _bleed * 2;

    final rec = dart_ui.PictureRecorder();
    final cvs = Canvas(rec, Rect.fromLTWH(0, 0, canvasW, canvasH));

    final double glyphTop = _bleed + (contentH - glyphHPx) / 2;
    final double labelTop = _bleed + (contentH - labelTp.height) / 2;

    cvs.save();
    cvs.translate(_bleed, glyphTop);
    drawGlyph(cvs);
    cvs.restore();

    final labelLeft = _bleed + glyphWPx + gapPx;
    haloTp.paint(cvs, Offset(labelLeft, labelTop));
    labelTp.paint(cvs, Offset(labelLeft, labelTop));

    final img = await rec.endRecording().toImage(canvasW.ceil(), canvasH.ceil());
    final data = await img.toByteData(format: dart_ui.ImageByteFormat.png);

    final anchor = Offset(
      (_bleed + anchorXPx) / canvasW,
      (glyphTop + anchorYPx) / canvasH,
    );

    return MarkerVisual(
      BitmapDescriptor.bytes(
        data!.buffer.asUint8List(),
        imagePixelRatio: dpr,
      ),
      anchor,
    );
  }
}
