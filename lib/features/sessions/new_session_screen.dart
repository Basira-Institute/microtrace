import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/scientific_app_bar.dart';
import '../../core/widgets/scientific_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../shared/services/model_repository.dart';
import '../../shared/services/session_repository.dart';

class NewSessionScreen extends ConsumerStatefulWidget {
  const NewSessionScreen({super.key});

  @override
  ConsumerState<NewSessionScreen> createState() => _NewSessionScreenState();
}

class _NewSessionScreenState extends ConsumerState<NewSessionScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _specimenCodeController;
  late TextEditingController _operatorController;
  late TextEditingController _notesController;

  String _selectedSpecimenType = 'Direct Culture Mount (SDA)';
  String _selectedModuleId = AppConstants.moduleMycologyId;
  String _selectedOpticalProfile =
      '40x Achromat • Brightfield • Lactophenol Cotton Blue';

  final List<String> _specimenTypes = [
    'Direct Culture Mount (SDA)',
    'Skin Scraping (10% KOH)',
    'Nail Scraping (10% KOH)',
    'Gram-Stained Mucosal Smear',
    'Sputum Direct Examination',
    'Saline Wet Mount',
  ];

  final List<String> _opticalProfiles = [
    '40x Achromat • Brightfield • Lactophenol Cotton Blue',
    '100x Oil Immersion • Gram Stain',
    '40x Achromat • 10% KOH Mount',
    '10x Low Power Survey • Brightfield',
  ];

  @override
  void initState() {
    super.initState();
    final randomSuffix = (100 + DateTime.now().millisecond % 900).toString();
    _titleController = TextEditingController(
      text: 'Mycological Field Observation #$randomSuffix',
    );
    _specimenCodeController = TextEditingController(
      text: 'MYC-2026-$randomSuffix',
    );
    _operatorController = TextEditingController(text: 'Lab Tech (Primary)');
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _specimenCodeController.dispose();
    _operatorController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    final modelState = ref.read(modelRepositoryProvider);
    final selectedModule = modelState.modules.firstWhere(
      (m) => m.id == _selectedModuleId,
      orElse: () => modelState.modules.first,
    );

    final createdSession = ref
        .read(sessionRepositoryProvider.notifier)
        .createSession(
          title: _titleController.text.trim(),
          specimenCode: _specimenCodeController.text.trim(),
          specimenType: _selectedSpecimenType,
          moduleId: selectedModule.id,
          moduleName: selectedModule.name,
          captureProfile: _selectedOpticalProfile,
          operatorLabel: _operatorController.text.trim(),
          notes: _notesController.text.trim(),
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Session ${createdSession.specimenCode} initialized. Opening Capture Workspace...',
        ),
        backgroundColor: context.tokens.success,
      ),
    );

    // Navigate directly into Capture Workspace
    context.pushReplacement('/capture/${createdSession.id}');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final textPrimary = t.textPrimary;
    final textSecondary = t.textSecondary;

    final modelState = ref.watch(modelRepositoryProvider);

    return Scaffold(
      appBar: const ScientificAppBar(
        title: 'New Session',
        subtitle: 'MICROSCOPY SPECIMEN REGISTRATION',
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            18,
            14,
            18,
            36 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            // Informative Banner
            ScientificCard(
              backgroundColor: t.pillSurface.withValues(
                alpha: t.isDark ? 0.55 : 0.7,
              ),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: t.inkBorder, width: 1.2),
                    ),
                    child: Icon(
                      Icons.info_outline_rounded,
                      color: t.isDark ? t.accent : t.textPrimary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'All captured fields, quality metrics, and model evaluations will be permanently tagged with this session metadata.',
                      style: AppTypography.caption(t.textPrimary)
                          .copyWith(fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Specimen Code & Title
            Text(
              'SPECIMEN & SESSION IDENTITY',
              style: AppTypography.label(textSecondary),
            ),
            const SizedBox(height: 10),
            ScientificCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _specimenCodeController,
                    decoration: const InputDecoration(
                      labelText: 'Specimen Identifier / Slide Code *',
                      hintText: 'e.g. MYC-2026-085',
                      prefixIcon: Icon(Icons.qr_code_2_rounded, size: 20),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Specimen code is mandatory'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Session Title *',
                      hintText: 'e.g. Direct fungal culture mount inspection',
                      prefixIcon: Icon(Icons.edit_note_rounded, size: 20),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Session title is mandatory'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  _PickerField(
                    label: 'Preparation & Specimen Type',
                    value: _selectedSpecimenType,
                    icon: Icons.science_outlined,
                    options: _specimenTypes,
                    onSelected: (val) =>
                        setState(() => _selectedSpecimenType = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Analysis Module Selection
            Text(
              'ANALYSIS MODULE SELECTION',
              style: AppTypography.label(textSecondary),
            ),
            const SizedBox(height: 10),
            for (final module in modelState.modules) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ScientificCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  borderColor: _selectedModuleId == module.id
                      ? t.inkBorder
                      : t.borderStrong,
                  borderWidth: _selectedModuleId == module.id ? 1.8 : 1.2,
                  backgroundColor: _selectedModuleId == module.id
                      ? t.pillSurface
                      : (module.isAvailable ? t.surface : t.surfaceHigh),
                  onTap: module.isAvailable
                      ? () {
                          setState(() => _selectedModuleId = module.id);
                        }
                      : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Radio<String>(
                          value: module.id,
                          groupValue: _selectedModuleId,
                          activeColor: t.isDark ? t.accent : t.textPrimary,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          onChanged: module.isAvailable
                              ? (val) {
                                  if (val != null) {
                                    setState(() => _selectedModuleId = val);
                                  }
                                }
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    module.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.title(textPrimary)
                                        .copyWith(fontSize: 14, height: 1.25),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(
                                  label: module.isAvailable
                                      ? 'INSTALLED'
                                      : 'ROADMAP',
                                  type: module.isAvailable
                                      ? BadgeType.pass
                                      : BadgeType.neutral,
                                  isCompact: true,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              module.shortDescription,
                              style: AppTypography.caption(textSecondary)
                                  .copyWith(fontSize: 12, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Optical & Microscope Settings
            Text(
              'OPTICAL ACQUISITION PROFILE',
              style: AppTypography.label(textSecondary),
            ),
            const SizedBox(height: 10),
            ScientificCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PickerField(
                    label: 'Microscope Objective & Illumination',
                    value: _selectedOpticalProfile,
                    icon: Icons.lens_blur_rounded,
                    options: _opticalProfiles,
                    onSelected: (val) =>
                        setState(() => _selectedOpticalProfile = val),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _operatorController,
                    decoration: const InputDecoration(
                      labelText: 'Operator / Microscopist Name',
                      hintText: 'e.g. Dr. H. Vance / Lab Tech A.S.',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Clinical / Research Notes (Optional)',
                      hintText: 'e.g. Patient scraping, KOH cleared for 20 mins, check for septate branching.',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Submit Button
            FilledButton(
              onPressed: _handleSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: t.accent,
                foregroundColor: t.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: t.inkBorder, width: 1.5),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.camera_alt_outlined, size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'PROCEED TO CAPTURE WORKSPACE',
                        style: AppTypography.technicalMono(
                          t.onAccent,
                          fontSize: 13,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final List<String> options;
  final ValueChanged<String> onSelected;

  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Material(
      color: t.surfaceHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openPicker(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: t.borderStrong, width: 1.2),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: t.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: AppTypography.caption(t.textMuted)
                          .copyWith(fontSize: 10.5),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body(
                        t.textPrimary,
                      ).copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 22,
                color: t.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPicker(BuildContext context) async {
    Haptics.tap();
    final t = context.tokens;
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: t.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: t.inkBorder, width: 1.5)),
        ),
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          24 + MediaQuery.viewPaddingOf(ctx).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: t.borderStrong,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              label,
              style: AppTypography.title(t.textPrimary).copyWith(fontSize: 17),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.52,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: options.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final opt = options[i];
                  final selected = opt == value;
                  return ScientificCard(
                    onTap: () => Navigator.of(ctx).pop(opt),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    backgroundColor: selected ? t.pillSurface : t.surface,
                    borderColor: selected ? t.inkBorder : t.borderStrong,
                    borderWidth: selected ? 1.6 : 1.1,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            opt,
                            style: AppTypography.body(t.textPrimary).copyWith(
                              fontSize: 13.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (selected)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: t.isDark ? t.accent : t.textPrimary,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null) {
      Haptics.select();
      onSelected(picked);
    }
  }
}
