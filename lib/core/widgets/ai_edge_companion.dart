import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../utils/haptics.dart';

/// Animated MICROTRACE AI companion peeking from the right screen edge.
///
/// Inspired by tactile lab mascots: pulses and blinks periodically, can be
/// dragged vertically along the edge, and opens the Local AI Copilot when tapped
/// or pulled inward.
class AiEdgeCompanion extends StatefulWidget {
  final VoidCallback onOpen;
  final double initialTop;

  const AiEdgeCompanion({
    super.key,
    required this.onOpen,
    this.initialTop = 64,
  });

  @override
  State<AiEdgeCompanion> createState() => _AiEdgeCompanionState();
}

class _AiEdgeCompanionState extends State<AiEdgeCompanion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _pulseTimer;
  late double _topOffset;
  double _dragPullX = 0.0;
  bool _triggeredOnDrag = false;

  @override
  void initState() {
    super.initState();
    _topOffset = widget.initialTop;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (mounted && !_controller.isAnimating) {
        _controller.forward(from: 0.0);
      }
    });
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final maxTop = (MediaQuery.sizeOf(context).height - 220).clamp(
      120.0,
      520.0,
    );

    return Positioned(
      right: 0,
      top: _topOffset.clamp(56.0, maxTop),
      child: Tooltip(
        message: 'Local AI copilot',
        child: Semantics(
          button: true,
          label: 'Local AI copilot',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.tap();
              widget.onOpen();
            },
            onPanStart: (_) {
              _triggeredOnDrag = false;
            },
            onPanUpdate: (details) {
              setState(() {
                _topOffset = (_topOffset + details.delta.dy).clamp(
                  56.0,
                  maxTop,
                );
                _dragPullX = (_dragPullX - details.delta.dx).clamp(0.0, 36.0);
              });
              if (!_triggeredOnDrag && _dragPullX >= 26.0) {
                _triggeredOnDrag = true;
                Haptics.select();
                widget.onOpen();
              }
            },
            onPanEnd: (_) {
              setState(() => _dragPullX = 0.0);
            },
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final v = _controller.value;
                final bobY = -math.sin(v * math.pi) * 4.5;
                final peekX = _dragPullX + (math.sin(v * math.pi) * 4.0);
                final isBlinking = v > 0.42 && v < 0.62;

                return Transform.translate(
                  offset: Offset(-peekX, bobY),
                  child: SizedBox(
                    width: 48,
                    height: 68,
                    child: CustomPaint(
                      painter: _SporeCompanionPainter(
                        bodyColor: t.isDark
                            ? t.accent.withValues(alpha: 0.92)
                            : t.pillSurface,
                        spotColor: t.isDark
                            ? t.onAccent.withValues(alpha: 0.16)
                            : t.accent.withValues(alpha: 0.45),
                        borderColor: t.inkBorder,
                        eyeColor: t.isDark ? t.onAccent : t.inkBorder,
                        isBlinking: isBlinking,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SporeCompanionPainter extends CustomPainter {
  final Color bodyColor;
  final Color spotColor;
  final Color borderColor;
  final Color eyeColor;
  final bool isBlinking;

  _SporeCompanionPainter({
    required this.bodyColor,
    required this.spotColor,
    required this.borderColor,
    required this.eyeColor,
    required this.isBlinking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyPath = Path()
      ..moveTo(w + 2, 10)
      ..cubicTo(w * 0.42, 4, 6, 16, 6, h * 0.48)
      ..cubicTo(6, h * 0.78, w * 0.36, h * 0.92, w + 2, h - 8)
      ..close();

    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()..color = bodyColor;

    canvas.drawLine(const Offset(18, 17), const Offset(13, 8), strokePaint);
    canvas.drawCircle(const Offset(12, 7), 3.2, fillPaint);
    canvas.drawCircle(const Offset(12, 7), 3.2, strokePaint);

    canvas.drawPath(bodyPath, fillPaint);

    canvas.drawCircle(
      Offset(w * 0.66, h * 0.30),
      6.5,
      Paint()..color = spotColor,
    );
    canvas.drawCircle(
      Offset(w * 0.56, h * 0.72),
      4.0,
      Paint()..color = spotColor,
    );

    canvas.drawPath(bodyPath, strokePaint);

    final eyePaint = Paint()..color = eyeColor;
    if (isBlinking) {
      final blinkPaint = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(17, h * 0.46), Offset(22, h * 0.46), blinkPaint);
      canvas.drawLine(Offset(29, h * 0.44), Offset(34, h * 0.44), blinkPaint);
    } else {
      canvas.drawCircle(Offset(20, h * 0.46), 2.6, eyePaint);
      canvas.drawCircle(Offset(32, h * 0.44), 2.6, eyePaint);
    }

    final smilePaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final smile = Path()
      ..moveTo(22, h * 0.55)
      ..quadraticBezierTo(26.5, h * 0.60, 31, h * 0.54);
    canvas.drawPath(smile, smilePaint);
  }

  @override
  bool shouldRepaint(covariant _SporeCompanionPainter old) =>
      bodyColor != old.bodyColor ||
      spotColor != old.spotColor ||
      borderColor != old.borderColor ||
      eyeColor != old.eyeColor ||
      isBlinking != old.isBlinking;
}

/// Standalone centered animated AI companion avatar for the AI Chat screen.
class AiCompanionAvatar extends StatefulWidget {
  final double size;

  const AiCompanionAvatar({super.key, this.size = 44});

  @override
  State<AiCompanionAvatar> createState() => _AiCompanionAvatarState();
}

class _AiCompanionAvatarState extends State<AiCompanionAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _pulseTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (mounted && !_controller.isAnimating) {
        _controller.forward(from: 0.0);
      }
    });
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final v = _controller.value;
        final bobY = -math.sin(v * math.pi) * (widget.size * 0.07);
        final isBlinking = v > 0.42 && v < 0.62;
        return Transform.translate(
          offset: Offset(0, bobY),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _FullSporePainter(
                bodyColor: t.isDark
                    ? t.accent.withValues(alpha: 0.92)
                    : t.pillSurface,
                spotColor: t.isDark
                    ? t.onAccent.withValues(alpha: 0.16)
                    : t.accent.withValues(alpha: 0.45),
                borderColor: t.inkBorder,
                eyeColor: t.isDark ? t.onAccent : t.inkBorder,
                isBlinking: isBlinking,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FullSporePainter extends CustomPainter {
  final Color bodyColor;
  final Color spotColor;
  final Color borderColor;
  final Color eyeColor;
  final bool isBlinking;

  _FullSporePainter({
    required this.bodyColor,
    required this.spotColor,
    required this.borderColor,
    required this.eyeColor,
    required this.isBlinking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.045).clamp(1.5, 2.5)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillPaint = Paint()..color = bodyColor;

    // Antenna buds
    canvas.drawLine(
      Offset(w * 0.36, h * 0.24),
      Offset(w * 0.28, h * 0.10),
      strokePaint,
    );
    canvas.drawCircle(Offset(w * 0.26, h * 0.09), w * 0.06, fillPaint);
    canvas.drawCircle(Offset(w * 0.26, h * 0.09), w * 0.06, strokePaint);

    canvas.drawLine(
      Offset(w * 0.66, h * 0.23),
      Offset(w * 0.74, h * 0.11),
      strokePaint,
    );
    canvas.drawCircle(Offset(w * 0.75, h * 0.10), w * 0.05, fillPaint);
    canvas.drawCircle(Offset(w * 0.75, h * 0.10), w * 0.05, strokePaint);

    final rect = Rect.fromLTWH(w * 0.12, h * 0.20, w * 0.76, h * 0.72);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.36));
    canvas.drawRRect(rrect, fillPaint);

    // Organelle spots
    canvas.drawCircle(
      Offset(w * 0.66, h * 0.36),
      w * 0.10,
      Paint()..color = spotColor,
    );
    canvas.drawCircle(
      Offset(w * 0.30, h * 0.72),
      w * 0.07,
      Paint()..color = spotColor,
    );

    canvas.drawRRect(rrect, strokePaint);

    // Eyes + smile
    final eyePaint = Paint()..color = eyeColor;
    if (isBlinking) {
      final blinkPaint = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.045).clamp(1.5, 2.4)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(w * 0.34, h * 0.52),
        Offset(w * 0.43, h * 0.52),
        blinkPaint,
      );
      canvas.drawLine(
        Offset(w * 0.57, h * 0.52),
        Offset(w * 0.66, h * 0.52),
        blinkPaint,
      );
    } else {
      canvas.drawCircle(Offset(w * 0.39, h * 0.52), w * 0.052, eyePaint);
      canvas.drawCircle(Offset(w * 0.61, h * 0.52), w * 0.052, eyePaint);
    }

    final smilePaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.04).clamp(1.4, 2.2)
      ..strokeCap = StrokeCap.round;
    final smile = Path()
      ..moveTo(w * 0.42, h * 0.63)
      ..quadraticBezierTo(w * 0.50, h * 0.70, w * 0.58, h * 0.63);
    canvas.drawPath(smile, smilePaint);
  }

  @override
  bool shouldRepaint(covariant _FullSporePainter old) =>
      bodyColor != old.bodyColor ||
      spotColor != old.spotColor ||
      borderColor != old.borderColor ||
      eyeColor != old.eyeColor ||
      isBlinking != old.isBlinking;
}
