import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../shared/services/pet_companion_provider.dart';
import '../utils/haptics.dart';
import 'pet_sprite_view.dart';

/// Interactive animated anime AI companion peeking from the right screen edge.
///
/// Idles and waves periodically, walks/jogs when dragged along the edge, and
/// jumps happily before opening the Local AI Copilot when tapped or pulled in.
class AiEdgeCompanion extends ConsumerStatefulWidget {
  final VoidCallback onOpen;
  final double initialTop;

  const AiEdgeCompanion({
    super.key,
    required this.onOpen,
    this.initialTop = 64,
  });

  @override
  ConsumerState<AiEdgeCompanion> createState() => _AiEdgeCompanionState();
}

class _AiEdgeCompanionState extends ConsumerState<AiEdgeCompanion> {
  Timer? _behaviorTimer;
  Timer? _moodTimer;
  late double _topOffset;
  double _dragPullX = 0.0;
  bool _triggeredOnDrag = false;
  PetAnimState _anim = PetAnimState.idle;
  int _cycleCount = 0;

  @override
  void initState() {
    super.initState();
    _topOffset = widget.initialTop;
    _behaviorTimer = Timer.periodic(const Duration(milliseconds: 3400), (_) {
      if (!mounted ||
          _anim == PetAnimState.jog ||
          _anim == PetAnimState.walkLeft) {
        return;
      }
      _cycleCount++;
      setState(() {
        _anim = switch (_cycleCount % 4) {
          1 => PetAnimState.wave,
          3 => PetAnimState.inspect,
          _ => PetAnimState.idle,
        };
      });
      if (_anim != PetAnimState.idle) {
        _moodTimer?.cancel();
        _moodTimer = Timer(const Duration(milliseconds: 1200), () {
          if (mounted) setState(() => _anim = PetAnimState.idle);
        });
      }
    });
  }

  @override
  void dispose() {
    _behaviorTimer?.cancel();
    _moodTimer?.cancel();
    super.dispose();
  }

  void _triggerOpen() {
    _moodTimer?.cancel();
    setState(() => _anim = PetAnimState.jump);
    widget.onOpen();
    _moodTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _anim = PetAnimState.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(companionPetProvider);
    final maxTop = (MediaQuery.sizeOf(context).height - 230).clamp(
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
              _triggerOpen();
            },
            onPanStart: (_) {
              _triggeredOnDrag = false;
              _moodTimer?.cancel();
              setState(() => _anim = PetAnimState.jog);
            },
            onPanUpdate: (details) {
              setState(() {
                _topOffset = (_topOffset + details.delta.dy).clamp(
                  56.0,
                  maxTop,
                );
                _dragPullX = (_dragPullX - details.delta.dx).clamp(0.0, 44.0);
                _anim = _dragPullX > 8
                    ? PetAnimState.walkLeft
                    : PetAnimState.jog;
              });
              if (!_triggeredOnDrag && _dragPullX >= 26.0) {
                _triggeredOnDrag = true;
                Haptics.select();
                _triggerOpen();
              }
            },
            onPanEnd: (_) {
              setState(() {
                _dragPullX = 0.0;
                _anim = PetAnimState.wave;
              });
              _moodTimer?.cancel();
              _moodTimer = Timer(const Duration(milliseconds: 900), () {
                if (mounted) setState(() => _anim = PetAnimState.idle);
              });
            },
            onPanCancel: () {
              setState(() {
                _dragPullX = 0.0;
                _anim = PetAnimState.idle;
              });
            },
            child: Transform.translate(
              offset: Offset(12 - _dragPullX, 0),
              child: Transform.rotate(
                angle: _dragPullX > 8 ? -0.08 : -0.18,
                child: PetSpriteView(
                  assetPath: pet.assetPath,
                  animState: _anim,
                  size: 74,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive anime companion widget for the AI Chat header and welcome stage.
///
/// When [interactive] is true, the character stands freely (no card or circle)
/// and autonomously walks, waves, jumps, and responds to taps and drags.
class AiCompanionAvatar extends ConsumerStatefulWidget {
  final double size;
  final bool interactive;

  const AiCompanionAvatar({
    super.key,
    this.size = 44,
    this.interactive = false,
  });

  @override
  ConsumerState<AiCompanionAvatar> createState() => _AiCompanionAvatarState();
}

class _AiCompanionAvatarState extends ConsumerState<AiCompanionAvatar> {
  static const List<String> _greetings = [
    'Ready to inspect!',
    'Tap me or drag to walk',
    'Offline & private',
    'Need a hand with a slide?',
  ];

  Timer? _roamTimer;
  Timer? _stepTimer;
  Timer? _bubbleTimer;
  PetAnimState _anim = PetAnimState.idle;
  double _xOffset = 0.0;
  double _walkDir = 1.0;
  bool _isDragging = false;
  String? _speech;
  int _tapIndex = 0;

  @override
  void initState() {
    super.initState();
    if (widget.interactive) {
      _startBehaviorLoops();
    }
  }

  void _startBehaviorLoops() {
    _roamTimer = Timer.periodic(const Duration(milliseconds: 2800), (_) {
      if (!mounted || _isDragging) return;
      final step = math.Random().nextInt(5);
      setState(() {
        switch (step) {
          case 0:
            _walkDir = 1.0;
            _anim = PetAnimState.walkRight;
          case 1:
            _walkDir = -1.0;
            _anim = PetAnimState.walkLeft;
          case 2:
            _anim = PetAnimState.wave;
          case 3:
            _anim = PetAnimState.inspect;
          default:
            _anim = PetAnimState.idle;
        }
      });
    });

    _stepTimer = Timer.periodic(const Duration(milliseconds: 60), (_) {
      if (!mounted || _isDragging) return;
      if (_anim == PetAnimState.walkRight || _anim == PetAnimState.walkLeft) {
        setState(() {
          _xOffset += _walkDir * 1.4;
          if (_xOffset >= 64) {
            _xOffset = 64;
            _walkDir = -1.0;
            _anim = PetAnimState.walkLeft;
          } else if (_xOffset <= -64) {
            _xOffset = -64;
            _walkDir = 1.0;
            _anim = PetAnimState.walkRight;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _roamTimer?.cancel();
    _stepTimer?.cancel();
    _bubbleTimer?.cancel();
    super.dispose();
  }

  void _triggerEmote(PetAnimState state, {String? bubble}) {
    Haptics.tap();
    _bubbleTimer?.cancel();
    setState(() {
      _anim = state;
      if (bubble != null) _speech = bubble;
    });
    _bubbleTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) {
        setState(() {
          _speech = null;
          if (!_isDragging &&
              _anim != PetAnimState.walkLeft &&
              _anim != PetAnimState.walkRight) {
            _anim = PetAnimState.idle;
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(companionPetProvider);
    final t = context.tokens;

    if (!widget.interactive) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _triggerEmote(PetAnimState.wave),
        child: PetSpriteView(
          assetPath: pet.assetPath,
          animState: _anim,
          size: widget.size,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: _speech == null ? 0.0 : 1.0,
          child: Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: t.border),
            ),
            child: Text(
              _speech ?? '',
              style: AppTypography.caption(t.textPrimary)
                  .copyWith(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _tapIndex++;
            final emotes = [
              PetAnimState.wave,
              PetAnimState.jump,
              PetAnimState.inspect,
            ];
            final chosen = emotes[_tapIndex % emotes.length];
            _triggerEmote(
              chosen,
              bubble: _greetings[_tapIndex % _greetings.length],
            );
          },
          onLongPress: () => _triggerEmote(PetAnimState.jump, bubble: 'Hop!'),
          onHorizontalDragStart: (_) {
            setState(() => _isDragging = true);
          },
          onHorizontalDragUpdate: (details) {
            setState(() {
              _xOffset = (_xOffset + details.delta.dx).clamp(-96.0, 96.0);
              if (details.delta.dx.abs() > 0.3) {
                _anim = details.delta.dx >= 0
                    ? PetAnimState.walkRight
                    : PetAnimState.walkLeft;
              }
            });
          },
          onHorizontalDragEnd: (_) {
            setState(() {
              _isDragging = false;
              _anim = PetAnimState.wave;
            });
          },
          child: SizedBox(
            height: widget.size + 14,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Transform.translate(
                  offset: Offset(_xOffset, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PetSpriteView(
                        assetPath: pet.assetPath,
                        animState: _anim,
                        size: widget.size,
                      ),
                      Container(
                        width: widget.size * 0.56,
                        height: 6,
                        decoration: BoxDecoration(
                          color: t.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _MiniActionPill(
              label: 'Wave',
              active: _anim == PetAnimState.wave,
              onTap: () =>
                  _triggerEmote(PetAnimState.wave, bubble: 'Hey there!'),
            ),
            _MiniActionPill(
              label: 'Walk',
              active:
                  _anim == PetAnimState.walkRight ||
                  _anim == PetAnimState.walkLeft,
              onTap: () {
                Haptics.tap();
                setState(() {
                  _walkDir = _walkDir >= 0 ? -1.0 : 1.0;
                  _anim = _walkDir >= 0
                      ? PetAnimState.walkRight
                      : PetAnimState.walkLeft;
                });
              },
            ),
            _MiniActionPill(
              label: 'Jump',
              active: _anim == PetAnimState.jump,
              onTap: () => _triggerEmote(PetAnimState.jump, bubble: 'Woohoo!'),
            ),
            _MiniActionPill(
              label: 'Inspect',
              active: _anim == PetAnimState.inspect,
              onTap: () =>
                  _triggerEmote(PetAnimState.inspect, bubble: 'Analyzing...'),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniActionPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _MiniActionPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: active ? t.accentSoft : t.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? t.accent : t.border),
          ),
          child: Text(
            label,
            style: AppTypography.caption(active ? t.accent : t.textSecondary)
                .copyWith(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
          ),
        ),
      ),
    );
  }
}
