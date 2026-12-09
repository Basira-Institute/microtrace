import 'dart:ui';

import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../utils/haptics.dart';

class FloatingNavItem {
  final IconData icon;
  final String label;

  const FloatingNavItem({required this.icon, required this.label});
}

/// Floating glass capsule navigation bar with a sliding active pill and
/// horizontal scrub/slide gesture support across destinations.
class FloatingNavBar extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;
  final List<FloatingNavItem> items;

  const FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
    required this.items,
  });

  @override
  State<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends State<FloatingNavBar> {
  void _handleSlide(double localDx, double totalWidth) {
    if (totalWidth <= 0 || widget.items.isEmpty) return;
    final clamped = localDx.clamp(0.0, totalWidth - 0.01);
    final targetIndex = (clamped / totalWidth * widget.items.length)
        .floor()
        .clamp(0, widget.items.length - 1);
    if (targetIndex != widget.selectedIndex) {
      Haptics.select();
      widget.onTap(targetIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        0,
        18,
        14 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: t.isDark ? 0.55 : 0.12),
              blurRadius: 30,
              offset: const Offset(0, 14),
              spreadRadius: -6,
            ),
            BoxShadow(
              color: t.accent.withValues(alpha: t.isDark ? 0.05 : 0.08),
              blurRadius: 24,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              height: 70,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: t.surface.withValues(alpha: t.isDark ? 0.88 : 0.94),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: t.isDark ? t.inkBorder : t.borderStrong,
                  width: 1.2,
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final count = widget.items.length;
                  final itemWidth = count > 0
                      ? constraints.maxWidth / count
                      : 0.0;

                  return GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragStart: (d) =>
                        _handleSlide(d.localPosition.dx, constraints.maxWidth),
                    onHorizontalDragUpdate: (d) =>
                        _handleSlide(d.localPosition.dx, constraints.maxWidth),
                    child: Stack(
                      children: [
                        // Sliding active pill indicator
                        if (count > 0)
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            left: widget.selectedIndex * itemWidth,
                            top: 0,
                            bottom: 0,
                            width: itemWidth,
                            child: Container(
                              decoration: BoxDecoration(
                                color: t.pillSurface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: t.isDark ? t.accent : t.inkBorder,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            for (var i = 0; i < count; i++)
                              Expanded(
                                child: _NavDestination(
                                  item: widget.items[i],
                                  selected: i == widget.selectedIndex,
                                  onTap: () {
                                    if (i == widget.selectedIndex) return;
                                    Haptics.select();
                                    widget.onTap(i);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavDestination extends StatelessWidget {
  final FloatingNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavDestination({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: selected ? 1.04 : 0.96,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    item.icon,
                    size: selected ? 22 : 21,
                    color: selected
                        ? (t.isDark ? t.accent : t.textPrimary)
                        : t.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AppTypography.caption(
                        selected
                            ? (t.isDark ? t.accent : t.textPrimary)
                            : t.textMuted,
                      ).copyWith(
                        fontSize: 10,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        letterSpacing: 0.1,
                        height: 1.0,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
