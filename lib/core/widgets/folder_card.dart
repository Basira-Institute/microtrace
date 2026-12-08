import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../utils/haptics.dart';

/// Tactile folder-tabbed card inspired by laboratory specimen folders.
///
/// Renders a raised top-left tab, crisp ink border, and flat surface fill
/// using MICROTRACE's semantic palette.
class FolderCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? tabColor;
  final Color? borderColor;
  final double borderWidth;
  final double borderRadius;
  final double tabHeight;
  final double tabWidthFraction;

  const FolderCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 18),
    this.onTap,
    this.backgroundColor,
    this.tabColor,
    this.borderColor,
    this.borderWidth = 1.5,
    this.borderRadius = 20,
    this.tabHeight = 16,
    this.tabWidthFraction = 0.36,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fill = backgroundColor ?? t.surface;
    final tabFill =
        tabColor ??
        (t.isDark
            ? Color.alphaBlend(t.accent.withValues(alpha: 0.14), fill)
            : Color.alphaBlend(Colors.black.withValues(alpha: 0.05), fill));
    final stroke = borderColor ?? t.inkBorder;

    final body = CustomPaint(
      painter: _FolderPainter(
        fillColor: fill,
        tabFillColor: tabFill,
        borderColor: stroke,
        borderWidth: borderWidth,
        radius: borderRadius,
        tabHeight: tabHeight,
        tabWidthFraction: tabWidthFraction,
      ),
      child: Padding(
        padding: EdgeInsets.only(top: tabHeight).add(padding),
        child: child,
      ),
    );

    if (onTap == null) return body;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: () {
          Haptics.tap();
          onTap!();
        },
        child: body,
      ),
    );
  }
}

class _FolderPainter extends CustomPainter {
  final Color fillColor;
  final Color tabFillColor;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final double tabHeight;
  final double tabWidthFraction;

  _FolderPainter({
    required this.fillColor,
    required this.tabFillColor,
    required this.borderColor,
    required this.borderWidth,
    required this.radius,
    required this.tabHeight,
    required this.tabWidthFraction,
  });

  Path _buildFolderPath(Size size) {
    final w = size.width;
    final h = size.height;
    final r = radius.clamp(8.0, h / 3);
    final th = tabHeight;
    final tabEnd = (w * tabWidthFraction).clamp(72.0, w - r * 2 - 20);
    const slope = 18.0;

    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(tabEnd - slope, 0)
      ..cubicTo(
        tabEnd - slope * 0.35,
        0,
        tabEnd - slope * 0.15,
        th,
        tabEnd + slope * 0.45,
        th,
      )
      ..lineTo(w - r, th)
      ..quadraticBezierTo(w, th, w, th + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildFolderPath(size);

    // Subtle tab strip behind the body if tabFillColor differs
    if (tabFillColor != fillColor) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, tabHeight + 2),
        Paint()..color = tabFillColor,
      );
      canvas.drawRect(
        Rect.fromLTWH(0, tabHeight, size.width, size.height - tabHeight),
        Paint()..color = fillColor,
      );
      canvas.restore();
    } else {
      canvas.drawPath(path, Paint()..color = fillColor);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _FolderPainter old) =>
      fillColor != old.fillColor ||
      tabFillColor != old.tabFillColor ||
      borderColor != old.borderColor ||
      borderWidth != old.borderWidth ||
      radius != old.radius ||
      tabHeight != old.tabHeight ||
      tabWidthFraction != old.tabWidthFraction;
}
