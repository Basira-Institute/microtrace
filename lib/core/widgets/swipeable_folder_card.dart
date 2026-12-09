import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../shared/models/session.dart';
import '../../shared/services/session_repository.dart';
import '../utils/haptics.dart';

/// Wraps a folder card so swiping horizontally (left or right) smoothly reveals
/// Edit and Delete action buttons behind the card.
class SwipeableSessionFolder extends StatefulWidget {
  final Widget child;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const SwipeableSessionFolder({
    super.key,
    required this.child,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<SwipeableSessionFolder> createState() => _SwipeableSessionFolderState();
}

class _SwipeableSessionFolderState extends State<SwipeableSessionFolder>
    with SingleTickerProviderStateMixin {
  static const double _actionExtent = 138.0;

  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;
  double _dragOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _snapController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
        )..addListener(() {
          if (_snapAnimation != null) {
            setState(() {
              _dragOffset = _snapAnimation!.value;
            });
          }
        });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _snapAnimation = Tween<double>(begin: _dragOffset, end: target).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutCubic),
    );
    _snapController.forward(from: 0.0);
  }

  void _close() => _animateTo(0.0);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final revealProgress = (_dragOffset.abs() / _actionExtent).clamp(0.0, 1.0);
    final showOnLeft = _dragOffset > 0;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) {
        _snapController.stop();
      },
      onHorizontalDragUpdate: (details) {
        setState(() {
          _dragOffset = (_dragOffset + details.delta.dx).clamp(
            -_actionExtent - 16,
            _actionExtent + 16,
          );
        });
      },
      onHorizontalDragEnd: (details) {
        final vx = details.primaryVelocity ?? 0.0;
        if (vx.abs() > 360) {
          if (vx < 0 && _dragOffset <= 0) {
            Haptics.select();
            _animateTo(-_actionExtent);
            return;
          }
          if (vx > 0 && _dragOffset >= 0) {
            Haptics.select();
            _animateTo(_actionExtent);
            return;
          }
          _close();
          return;
        }
        if (_dragOffset <= -_actionExtent * 0.42) {
          Haptics.select();
          _animateTo(-_actionExtent);
        } else if (_dragOffset >= _actionExtent * 0.42) {
          Haptics.select();
          _animateTo(_actionExtent);
        } else {
          _close();
        }
      },
      onTap: _dragOffset.abs() > 4 ? _close : null,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_dragOffset.abs() > 1)
            Positioned.fill(
              top: 12,
              child: Align(
                alignment: showOnLeft
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Opacity(
                    opacity: revealProgress,
                    child: Transform.scale(
                      scale: 0.88 + (0.12 * revealProgress),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _FolderActionButton(
                            key: const ValueKey('folder_action_edit'),
                            icon: Icons.edit_outlined,
                            label: 'Edit',
                            background: t.accentSoft,
                            foreground: t.accent,
                            borderColor: t.accent.withValues(alpha: 0.35),
                            onTap: () {
                              Haptics.tap();
                              _close();
                              widget.onEdit();
                            },
                          ),
                          const SizedBox(width: 8),
                          _FolderActionButton(
                            key: const ValueKey('folder_action_delete'),
                            icon: Icons.delete_outline_rounded,
                            label: 'Delete',
                            background: t.danger.withValues(alpha: 0.14),
                            foreground: t.danger,
                            borderColor: t.danger.withValues(alpha: 0.35),
                            onTap: () {
                              Haptics.tap();
                              _close();
                              widget.onDelete();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: Transform.translate(
              offset: Offset(_dragOffset, 0),
              child: IgnorePointer(
                ignoring: _dragOffset.abs() > 12,
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FolderActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color borderColor;
  final VoidCallback onTap;

  const _FolderActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 58,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: foreground, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTypography.caption(foreground)
                    .copyWith(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a themed bottom sheet to edit session title, specimen code, type,
/// status, and notes, persisting changes via [sessionRepositoryProvider].
Future<void> showEditSessionSheet(
  BuildContext context,
  WidgetRef ref,
  MicroscopySession session,
) async {
  final titleCtrl = TextEditingController(text: session.title);
  final codeCtrl = TextEditingController(text: session.specimenCode);
  final typeCtrl = TextEditingController(text: session.specimenType);
  final notesCtrl = TextEditingController(text: session.notes);
  var selectedStatus = session.status;

  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.tokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      final t = sheetCtx.tokens;
      return StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.viewInsetsOf(context).bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Edit Session',
                    style: AppTypography.headline(t.textPrimary)
                        .copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Update specimen metadata or status',
                    style: AppTypography.caption(t.textMuted),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Session title',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: codeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Specimen ID',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: typeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Specimen type',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'STATUS',
                    style: AppTypography.technicalMono(
                      t.textMuted,
                      fontSize: 11,
                      weight: FontWeight.w700,
                    ).copyWith(letterSpacing: 1.0),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: SessionStatus.values.map((status) {
                      final active = selectedStatus == status;
                      return ChoiceChip(
                        label: Text(status.displayName),
                        selected: active,
                        selectedColor: t.accentSoft,
                        labelStyle:
                            AppTypography.caption(
                              active ? t.accent : t.textSecondary,
                            ).copyWith(
                              fontWeight: active
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                        side: BorderSide(color: active ? t.accent : t.border),
                        onSelected: (_) {
                          Haptics.select();
                          setModalState(() => selectedStatus = status);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            final nextTitle = titleCtrl.text.trim();
                            final nextCode = codeCtrl.text.trim();
                            final nextType = typeCtrl.text.trim();
                            ref
                                .read(sessionRepositoryProvider.notifier)
                                .updateSession(
                                  session.copyWith(
                                    title: nextTitle.isEmpty
                                        ? session.title
                                        : nextTitle,
                                    specimenCode: nextCode.isEmpty
                                        ? session.specimenCode
                                        : nextCode,
                                    specimenType: nextType.isEmpty
                                        ? session.specimenType
                                        : nextType,
                                    status: selectedStatus,
                                    notes: notesCtrl.text.trim(),
                                  ),
                                );
                            Haptics.success();
                            Navigator.of(sheetCtx).pop();
                          },
                          child: const Text('Save changes'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Prompts to confirm deleting [session] and removes it from
/// [sessionRepositoryProvider] if confirmed.
Future<void> confirmDeleteSession(
  BuildContext context,
  WidgetRef ref,
  MicroscopySession session,
) async {
  final t = context.tokens;
  final confirmed = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogCtx) => AlertDialog(
      backgroundColor: t.surface,
      title: Text('Delete session?', style: AppTypography.title(t.textPrimary)),
      content: Text(
        'Remove "${session.title}" (${session.specimenCode}) and its captured fields from local storage?',
        style: AppTypography.body(t.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogCtx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: t.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(dialogCtx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    Haptics.tap();
    ref.read(sessionRepositoryProvider.notifier).deleteSession(session.id);
  }
}
