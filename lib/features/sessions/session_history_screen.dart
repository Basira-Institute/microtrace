import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_icon_button.dart';
import '../../core/widgets/folder_card.dart';
import '../../core/widgets/scientific_app_bar.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/models/session.dart';
import '../../shared/services/session_repository.dart';

class SessionHistoryScreen extends ConsumerStatefulWidget {
  const SessionHistoryScreen({super.key});

  @override
  ConsumerState<SessionHistoryScreen> createState() =>
      _SessionHistoryScreenState();
}

class _SessionHistoryScreenState extends ConsumerState<SessionHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  SessionStatus? _selectedStatusFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allSessions = ref.watch(sessionRepositoryProvider);
    final t = context.tokens;
    final textPrimary = t.textPrimary;
    final textSecondary = t.textSecondary;

    final query = _searchController.text.trim().toLowerCase();
    final filteredSessions = allSessions.where((s) {
      final matchesSearch =
          query.isEmpty ||
          s.title.toLowerCase().contains(query) ||
          s.specimenCode.toLowerCase().contains(query) ||
          s.specimenType.toLowerCase().contains(query);

      final matchesStatus =
          _selectedStatusFilter == null || s.status == _selectedStatusFilter;

      return matchesSearch && matchesStatus;
    }).toList();

    return Scaffold(
      appBar: ScientificAppBar(
        title: 'Session History',
        subtitle: 'LOCAL MICROSCOPY ARCHIVE',
        actions: [
          AppIconButton(
            tooltip: 'New Session',
            icon: Icons.add_rounded,
            color: t.accent,
            onPressed: () => context.push('/new-session'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search by specimen ID, title, or type...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                // Lab Laps Segmented Pill Tab Bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: t.surfaceHigh,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: t.border),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _StatusSegmentTab(
                          label: 'All (${allSessions.length})',
                          selected: _selectedStatusFilter == null,
                          onTap: () {
                            Haptics.select();
                            setState(() => _selectedStatusFilter = null);
                          },
                        ),
                        _StatusSegmentTab(
                          label: 'In Progress',
                          selected:
                              _selectedStatusFilter == SessionStatus.inProgress,
                          onTap: () {
                            Haptics.select();
                            setState(
                              () => _selectedStatusFilter =
                                  SessionStatus.inProgress,
                            );
                          },
                        ),
                        _StatusSegmentTab(
                          label: 'Completed',
                          selected:
                              _selectedStatusFilter == SessionStatus.completed,
                          onTap: () {
                            Haptics.select();
                            setState(
                              () => _selectedStatusFilter =
                                  SessionStatus.completed,
                            );
                          },
                        ),
                        _StatusSegmentTab(
                          label: 'Reviewed',
                          selected:
                              _selectedStatusFilter == SessionStatus.reviewed,
                          onTap: () {
                            Haptics.select();
                            setState(
                              () => _selectedStatusFilter =
                                  SessionStatus.reviewed,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),

          // Session Records List
          Expanded(
            child: filteredSessions.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        24,
                        24,
                        110 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 48,
                            color: textSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No matching sessions found',
                            style: AppTypography.title(textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Try adjusting your search query or status filter.',
                            style: AppTypography.caption(textSecondary),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      10,
                      16,
                      110 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    itemCount: filteredSessions.length,
                    itemBuilder: (context, index) {
                      final session = filteredSessions[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: FolderCard(
                          onTap: () => context.push('/session/${session.id}'),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          tabColor: t.pillSurface,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    session.specimenCode,
                                    style: AppTypography.technicalMono(
                                      t.accent,
                                      fontSize: 12.5,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  StatusBadge(
                                    label: session.status.displayName,
                                    type:
                                        session.status == SessionStatus.reviewed
                                        ? BadgeType.pass
                                        : (session.status ==
                                                  SessionStatus.completed
                                              ? BadgeType.humanObservation
                                              : BadgeType.warning),
                                    isCompact: true,
                                  ),
                                  Text(
                                    Formatters.formatDateTime(
                                      session.createdAt,
                                    ),
                                    style: AppTypography.caption(textSecondary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                session.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.title(textPrimary),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 14,
                                runSpacing: 4,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.biotech,
                                        size: 14,
                                        color: textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 200,
                                        ),
                                        child: Text(
                                          session.specimenType,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.caption(
                                            textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.photo_library_outlined,
                                        size: 14,
                                        color: textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${session.images.length} fields',
                                        style: AppTypography.caption(
                                          textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (session.images.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                // Micro thumbnails strip
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final img in session.images)
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: Image.asset(
                                          img.assetPath,
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatusSegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StatusSegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? t.pillSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? t.inkBorder : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style:
              AppTypography.caption(
                selected
                    ? (t.isDark ? t.accent : t.textPrimary)
                    : t.textSecondary,
              ).copyWith(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
        ),
      ),
    );
  }
}
