import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Animation rows from the 8x9 Codex Anime Pets sprite atlas.
enum PetAnimState {
  idle(row: 0, frameCount: 6),
  walkRight(row: 1, frameCount: 8),
  walkLeft(row: 2, frameCount: 8),
  wave(row: 3, frameCount: 4),
  jump(row: 4, frameCount: 5),
  tired(row: 5, frameCount: 8),
  wait(row: 6, frameCount: 6),
  jog(row: 7, frameCount: 6),
  inspect(row: 8, frameCount: 6);

  final int row;
  final int frameCount;

  const PetAnimState({required this.row, required this.frameCount});
}

class _PetAtlasCache {
  static final Map<String, Future<ui.Image>> _futures = {};
  static final Map<String, ui.Image> _resolved = {};

  static ui.Image? getSync(String assetPath) => _resolved[assetPath];

  static Future<ui.Image> load(String assetPath) {
    return _futures.putIfAbsent(assetPath, () async {
      final data = await rootBundle.load(assetPath);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      _resolved[assetPath] = frame.image;
      return frame.image;
    });
  }
}

/// Renders an animated sprite frame from an 8x9 pet spritesheet atlas.
class PetSpriteView extends StatefulWidget {
  final String assetPath;
  final PetAnimState animState;
  final double size;
  final bool animate;
  final Duration frameDuration;

  const PetSpriteView({
    super.key,
    required this.assetPath,
    this.animState = PetAnimState.idle,
    this.size = 64,
    this.animate = true,
    this.frameDuration = const Duration(milliseconds: 145),
  });

  @override
  State<PetSpriteView> createState() => _PetSpriteViewState();
}

class _PetSpriteViewState extends State<PetSpriteView> {
  ui.Image? _atlas;
  Timer? _timer;
  int _frame = 0;

  @override
  void initState() {
    super.initState();
    _loadAtlas();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant PetSpriteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath) {
      _loadAtlas();
    }
    if (oldWidget.animState != widget.animState) {
      _frame = 0;
    }
    if (oldWidget.animate != widget.animate ||
        oldWidget.frameDuration != widget.frameDuration) {
      _syncTimer();
    }
  }

  Future<void> _loadAtlas() async {
    final cached = _PetAtlasCache.getSync(widget.assetPath);
    if (cached != null) {
      if (mounted) setState(() => _atlas = cached);
      return;
    }
    try {
      final img = await _PetAtlasCache.load(widget.assetPath);
      if (mounted) setState(() => _atlas = img);
    } catch (_) {
      // Graceful fallback when asset is unavailable in isolated widget tests
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    if (!widget.animate) return;
    _timer = Timer.periodic(widget.frameDuration, (_) {
      if (!mounted) return;
      setState(() {
        _frame = (_frame + 1) % widget.animState.frameCount;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.size * (96 / 104);
    final height = widget.size;

    return SizedBox(
      width: width,
      height: height,
      child: _atlas == null
          ? const SizedBox.shrink()
          : RepaintBoundary(
              child: CustomPaint(
                painter: _SpriteFramePainter(
                  image: _atlas!,
                  row: widget.animState.row,
                  col: _frame % widget.animState.frameCount,
                ),
              ),
            ),
    );
  }
}

class _SpriteFramePainter extends CustomPainter {
  static const int _cols = 8;
  static const int _rows = 9;

  final ui.Image image;
  final int row;
  final int col;

  _SpriteFramePainter({
    required this.image,
    required this.row,
    required this.col,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = image.width / _cols;
    final cellH = image.height / _rows;

    final src = Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH);
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);

    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _SpriteFramePainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.row != row ||
        oldDelegate.col != col;
  }
}
