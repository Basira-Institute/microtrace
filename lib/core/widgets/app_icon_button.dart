import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';
import '../utils/haptics.dart';

/// Compact circular icon action used in app bars and card corners.
class AppIconButton extends StatelessWidget {
  final IconData? icon;
  final Widget? child;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool showDot;
  final Color? color;
  final double size;

  const AppIconButton({
    super.key,
    this.icon,
    this.child,
    this.onPressed,
    this.tooltip,
    this.showDot = false,
    this.color,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final button = SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Material(
              color: t.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: t.isDark
                      ? t.inkBorder
                      : t.inkBorder.withValues(alpha: 0.25),
                  width: 1.3,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed == null
                    ? null
                    : () {
                        Haptics.tap();
                        onPressed!();
                      },
                child:
                    child ??
                    Icon(icon, size: 20, color: color ?? t.textSecondary),
              ),
            ),
          ),
          if (showDot)
            Positioned(
              right: 9,
              top: 9,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: t.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: t.surface, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
