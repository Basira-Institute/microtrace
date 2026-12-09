import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/app_icon_button.dart';
import '../../core/widgets/microscope_reticle_overlay.dart';
import '../../core/widgets/scientific_app_bar.dart';
import '../../shared/models/microscopy_image.dart';
import '../../shared/models/session.dart';
import '../../shared/services/file_storage_service.dart';
import '../../shared/services/image_quality_service.dart';
import '../../shared/services/session_repository.dart';
import 'widgets/filmstrip_view.dart';
import 'widgets/optical_guidance_sheet.dart';

class CaptureWorkspaceScreen extends ConsumerStatefulWidget {
  final String? sessionId;

  const CaptureWorkspaceScreen({super.key, this.sessionId});

  @override
  ConsumerState<CaptureWorkspaceScreen> createState() =>
      _CaptureWorkspaceScreenState();
}

class _CaptureWorkspaceScreenState extends ConsumerState<CaptureWorkspaceScreen>
    with WidgetsBindingObserver {
  final _uuid = const Uuid();

  // Hardware Camera Controller & State
  CameraController? _cameraController;
  List<CameraDescription> _availableCameras = [];
  bool _isCameraInitialized = false;
  bool _isCameraInitializing = true;
  String? _cameraErrorMessage;

  // Optical Hardware Boundaries
  double _minAvailableZoom = 1.0;
  double _maxAvailableZoom = 8.0;
  double _currentZoomLevel = 1.0;
  bool _isTorchOn = false;
  bool _isExposureLocked = false;
  bool _isFocusLocked = false;

  // UI & Optical Feed Controls
  double _sharpnessScore = 88.4;
  bool _showReticle = true;
  bool _isCapturing = false;

  // Simulated Bench Slides (used only when no hardware camera is present)
  int _selectedSlideIndex = 0;
  final List<Map<String, String>> _availableSlides = [
    {
      'name': 'Aspergillus niger (Culture Mount)',
      'asset': 'assets/sample_images/microscopy_aspergillus.png',
      'magnification': '40x Achromat • LCB',
      'sharpness': '89.2',
    },
    {
      'name': 'Candida albicans (Smear)',
      'asset': 'assets/sample_images/microscopy_candida.png',
      'magnification': '100x Oil Immersion • Gram',
      'sharpness': '91.5',
    },
    {
      'name': 'Trichophyton rubrum (KOH Prep)',
      'asset': 'assets/sample_images/microscopy_trichophyton.png',
      'magnification': '40x Achromat • 10% KOH',
      'sharpness': '76.8',
    },
    {
      'name': 'Penicillium chrysogenum (Slide)',
      'asset': 'assets/sample_images/microscopy_penicillium.png',
      'magnification': '40x Achromat • LCB',
      'sharpness': '84.0',
    },
  ];

  // Shutter Flash Animation & Feedback
  bool _isShutterFlashing = false;
  String? _recentFeedbackMessage;
  bool _recentFeedbackPassed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _cameraController = null;
      if (mounted) setState(() => _isCameraInitialized = false);
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    setState(() {
      _isCameraInitializing = true;
      _cameraErrorMessage = null;
    });

    try {
      final cameras = await availableCameras();
      _availableCameras = cameras;

      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _isCameraInitializing = false;
            _cameraErrorMessage = 'No optical camera hardware detected. Switched to Calibration Mode.';
          });
        }
        return;
      }

      // Default to rear-facing camera for microscope eyepiece adapters
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      _cameraController = controller;
      await controller.initialize();
      if (!mounted) return;

      try {
        _minAvailableZoom = await controller.getMinZoomLevel();
        _maxAvailableZoom = await controller.getMaxZoomLevel();
      } catch (_) {}

      setState(() {
        _isCameraInitialized = true;
        _isCameraInitializing = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCameraInitializing = false;
          _cameraErrorMessage =
              'Camera initialization: $e. Switched to Calibration Mode.';
        });
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_availableCameras.length <= 1) return;
    final currentIndex = _availableCameras.indexWhere(
      (c) => c.name == _cameraController?.description.name,
    );
    final nextIndex = (currentIndex + 1) % _availableCameras.length;
    final nextCamera = _availableCameras[nextIndex];

    await _cameraController?.dispose();
    final controller = CameraController(
      nextCamera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    _cameraController = controller;
    await controller.initialize();
    if (!mounted) return;

    try {
      _minAvailableZoom = await controller.getMinZoomLevel();
      _maxAvailableZoom = await controller.getMaxZoomLevel();
    } catch (_) {}

    setState(() {});
  }

  Future<void> _setZoom(double zoom) async {
    final clamped = zoom.clamp(_minAvailableZoom, _maxAvailableZoom);
    setState(() => _currentZoomLevel = clamped);

    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        await _cameraController!.setZoomLevel(clamped);
      } catch (_) {}
    }
  }

  Future<void> _toggleTorch() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      final next = !_isTorchOn;
      await _cameraController!.setFlashMode(
        next ? FlashMode.torch : FlashMode.off,
      );
      setState(() => _isTorchOn = next);
    } catch (_) {}
  }

  Future<void> _toggleExposureLock() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      final nextLocked = !_isExposureLocked;
      await _cameraController!.setExposureMode(
        nextLocked ? ExposureMode.locked : ExposureMode.auto,
      );
      setState(() => _isExposureLocked = nextLocked);
    } catch (_) {}
  }

  Future<void> _toggleFocusLock() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      final nextLocked = !_isFocusLocked;
      await _cameraController!.setFocusMode(
        nextLocked ? FocusMode.locked : FocusMode.auto,
      );
      setState(() => _isFocusLocked = nextLocked);
    } catch (_) {}
  }

  Future<void> _triggerCapture(MicroscopySession activeSession) async {
    if (_isCapturing) return;

    Haptics.success();
    setState(() {
      _isCapturing = true;
      _isShutterFlashing = true;
    });

    try {
      Uint8List imageBytes;
      String captureSource;

      if (_isCameraInitialized && _cameraController != null) {
        final xfile = await _cameraController!.takePicture();
        imageBytes = await xfile.readAsBytes();
        captureSource =
            'CameraX Live Stream (${_cameraController!.description.name})';
      } else {
        // Fallback: Read sample calibration slide from bundle
        final currentSlide = _availableSlides[_selectedSlideIndex];
        final byteData = await rootBundle.load(currentSlide['asset']!);
        imageBytes = byteData.buffer.asUint8List();
        captureSource = '${currentSlide['magnification']} (Calibration Mount)';
      }

      // 1. Run real-time heuristic assessment on the acquired frame
      final qualityMetrics = ImageQualityService.assessQualityFromBytes(
        imageBytes,
      );

      final imageId = _uuid.v4();
      final storage = ref.read(fileStorageServiceProvider);

      // 2. Persist raw capture file to disk
      final rawFilePath = await storage.saveRawCapture(
        imageId: imageId,
        bytes: imageBytes,
      );

      // 3. Automatically crop the active circular eyepiece FOV
      final croppedBytes = ImageQualityService.cropActiveEyepieceField(
        imageBytes,
      );
      await storage.saveDerivedCrop(imageId: imageId, bytes: croppedBytes);

      // 4. Construct immutable MicroscopyImage record
      final fieldIdx = activeSession.images.length + 1;
      final newImage = MicroscopyImage(
        id: imageId,
        sessionId: activeSession.id,
        fieldIndex: fieldIdx,
        assetPath: rawFilePath,
        capturedAt: DateTime.now(),
        captureProfile: captureSource,
        qualityMetrics: qualityMetrics,
        notes:
            'Field #$fieldIdx acquired. Zoom: ${_currentZoomLevel.toStringAsFixed(1)}x, '
            'Sharpness: ${qualityMetrics.laplacianSharpness.toStringAsFixed(1)} '
            '(${qualityMetrics.isPassed ? "PASS" : "WARN"}).',
      );

      // 5. Commit to Drift SQLite database
      ref
          .read(sessionRepositoryProvider.notifier)
          .addImageToSession(activeSession.id, newImage);

      final statusLabel = qualityMetrics.isPassed ? 'PASS' : 'WARN';
      final warningNote = qualityMetrics.warnings.isNotEmpty
          ? ' • ${qualityMetrics.warnings.first}'
          : '';

      if (mounted) {
        setState(() {
          _sharpnessScore = qualityMetrics.laplacianSharpness;
          _recentFeedbackPassed = qualityMetrics.isPassed;
          _recentFeedbackMessage =
              'Field #$fieldIdx Acquired • Sharpness: ${qualityMetrics.laplacianSharpness.toStringAsFixed(1)} ($statusLabel)$warningNote';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _recentFeedbackPassed = false;
          _recentFeedbackMessage = 'Capture error: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isShutterFlashing = false;
          _isCapturing = false;
        });
      }
    }

    // Auto dismiss feedback banner after 4.0s
    Future.delayed(const Duration(milliseconds: 4000), () {
      if (mounted && _recentFeedbackMessage != null) {
        setState(() => _recentFeedbackMessage = null);
      }
    });
  }

  void _showGuidanceModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const OpticalGuidanceSheet(),
    );
  }

  MicroscopySession _resolveOrCreateActiveSession(
    List<MicroscopySession> sessions,
  ) {
    if (widget.sessionId != null) {
      final found = sessions.where((s) => s.id == widget.sessionId).firstOrNull;
      if (found != null) return found;
    }

    if (sessions.isNotEmpty) {
      return sessions.first;
    }

    // No sessions exist in database: create a real initial session in SQLite
    return ref
        .read(sessionRepositoryProvider.notifier)
        .createSession(
          title: 'Direct Optical Acquisition',
          specimenCode:
              'SPEC-LIVE-${DateTime.now().millisecondsSinceEpoch % 10000}',
          specimenType: 'KOH Wet Mount',
          moduleId: AppConstants.moduleMycologyId,
          moduleName: 'Fungal Patch Classification',
          captureProfile: '40x Achromat • Brightfield',
          operatorLabel: 'Bench Operator',
          notes: 'Session created directly from capture workspace.',
        );
  }

  @override
  Widget build(BuildContext context) {
    final sessions = ref.watch(sessionRepositoryProvider);
    final activeSession = _resolveOrCreateActiveSession(sessions);
    final currentSlide = _availableSlides[_selectedSlideIndex];
    final t = context.tokens;

    final lensLabel = switch (_cameraController?.description.lensDirection) {
      CameraLensDirection.back => 'Rear',
      CameraLensDirection.front => 'Front',
      CameraLensDirection.external => 'External',
      null => 'Camera',
    };

    return Scaffold(
      backgroundColor: t.bg,
      appBar: ScientificAppBar(
        title: 'Capture Workspace',
        subtitle: '${activeSession.specimenCode} • ${activeSession.title}',
        showOfflineBadge: false,
        actions: [
          AppIconButton(
            tooltip: 'Alignment Guidance',
            icon: Icons.help_outline_rounded,
            color: t.textSecondary,
            size: 38,
            onPressed: _showGuidanceModal,
          ),
          const SizedBox(width: 6),
          AppIconButton(
            tooltip: 'Toggle Graticule & Reticle',
            icon: _showReticle ? Icons.grid_on_rounded : Icons.grid_off_rounded,
            color: _showReticle
                ? (t.isDark ? t.accent : t.textPrimary)
                : t.textMuted,
            size: 38,
            onPressed: () => setState(() => _showReticle = !_showReticle),
          ),
          const SizedBox(width: 6),
          AppIconButton(
            tooltip: 'Finish & Review',
            icon: Icons.check_rounded,
            color: t.isDark ? t.accent : t.textPrimary,
            size: 38,
            onPressed: () => context.push('/session/${activeSession.id}'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: t.inkBorder, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Central Optical Viewport with Hardware Preview or Calibration Slide
                    InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 5.0,
                      child: Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Hardware Camera Preview or Calibration Mount
                            if (_isCameraInitialized &&
                                _cameraController != null)
                              AspectRatio(
                                aspectRatio:
                                    1.0 / _cameraController!.value.aspectRatio,
                                child: CameraPreview(_cameraController!),
                              )
                            else
                              Transform.scale(
                                scale: _currentZoomLevel,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.black,
                                  ),
                                  child: Image.asset(
                                    currentSlide['asset']!,
                                    fit: BoxFit.contain,
                                    width: double.infinity,
                                  ),
                                ),
                              ),

                            // Optical Reticle & Graticule Overlay
                            MicroscopeReticleOverlay(
                              showApertureRing: _showReticle,
                              showGraticule: _showReticle,
                              sharpnessScore: _sharpnessScore,
                              opticalProfile: _isCameraInitialized
                                  ? 'CameraX • ${_currentZoomLevel.toStringAsFixed(1)}x'
                                  : currentSlide['magnification']!,
                              isSimulated: !_isCameraInitialized,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Shutter Flash Animation Effect
                    if (_isShutterFlashing)
                      Container(color: Colors.white.withOpacity(0.85)),

                    // Camera Initialization Spinner
                    if (_isCameraInitializing)
                      Positioned(
                        top: 16,
                        left: 20,
                        right: 20,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withOpacity(0.92),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.signal.withOpacity(0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.signal,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'INITIALIZING CAMERAX SENSOR STREAM...',
                                style: AppTypography.technicalMono(
                                  AppColors.signal,
                                  fontSize: 10,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Calibration Mode Notice (when running in web/emulator/no-camera environment)
                    if (!_isCameraInitialized &&
                        !_isCameraInitializing &&
                        _recentFeedbackMessage == null)
                      Positioned(
                        top: 16,
                        left: 20,
                        right: 20,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withOpacity(0.92),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.signal.withOpacity(0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.science,
                                color: AppColors.signal,
                                size: 14,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _cameraErrorMessage ??
                                      'BENCH CALIBRATION / TEST SLIDE MODE',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.technicalMono(
                                    Colors.white70,
                                    fontSize: 10,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Immediate Quality Feedback Toast
                    if (_recentFeedbackMessage != null)
                      Positioned(
                        top: 16,
                        left: 20,
                        right: 20,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: _recentFeedbackMessage != null ? 1.0 : 0.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A).withOpacity(0.95),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _recentFeedbackPassed
                                    ? AppColors.passGreen
                                    : AppColors.warningAmber,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _recentFeedbackPassed
                                      ? Icons.check_circle
                                      : Icons.warning_amber_rounded,
                                  color: _recentFeedbackPassed
                                      ? AppColors.passGreen
                                      : AppColors.warningAmber,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _recentFeedbackMessage!,
                                    style: AppTypography.technicalMono(
                                      Colors.white,
                                      fontSize: 11,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Compact Right-Edge Hardware Controls (never clipped)
                    Positioned(
                      right: 10,
                      top: 52,
                      child: _buildFloatingControlGroup(
                        t,
                        children: [
                          IconButton(
                            tooltip: 'Toggle Illumination Torch',
                            constraints: const BoxConstraints.tightFor(
                              width: 40,
                              height: 36,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              _isTorchOn ? Icons.flash_on : Icons.flash_off,
                              color: _isTorchOn
                                  ? (t.isDark ? t.accent : t.textPrimary)
                                  : t.textMuted,
                              size: 18,
                            ),
                            onPressed: _toggleTorch,
                          ),
                          Divider(color: t.border, height: 1),
                          IconButton(
                            tooltip: _isFocusLocked
                                ? 'Unlock Focus'
                                : 'Lock Focus',
                            constraints: const BoxConstraints.tightFor(
                              width: 40,
                              height: 36,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              _isFocusLocked
                                  ? Icons.center_focus_strong
                                  : Icons.center_focus_weak,
                              color: _isFocusLocked ? t.success : t.textMuted,
                              size: 18,
                            ),
                            onPressed: _toggleFocusLock,
                          ),
                          Divider(color: t.border, height: 1),
                          IconButton(
                            tooltip: _isExposureLocked
                                ? 'Unlock Exposure'
                                : 'Lock Exposure',
                            constraints: const BoxConstraints.tightFor(
                              width: 40,
                              height: 36,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              _isExposureLocked ? Icons.lock : Icons.lock_open,
                              color: _isExposureLocked
                                  ? t.success
                                  : t.textMuted,
                              size: 18,
                            ),
                            onPressed: _toggleExposureLock,
                          ),
                          if (_availableCameras.length > 1) ...[
                            Divider(color: t.border, height: 1),
                            IconButton(
                              tooltip: 'Switch Camera Sensor',
                              constraints: const BoxConstraints.tightFor(
                                width: 40,
                                height: 36,
                              ),
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Icons.cameraswitch_rounded,
                                color: t.textSecondary,
                                size: 17,
                              ),
                              onPressed: _switchCamera,
                            ),
                          ] else if (!_isCameraInitialized) ...[
                            Divider(color: t.border, height: 1),
                            IconButton(
                              tooltip: 'Next Calibration Specimen',
                              constraints: const BoxConstraints.tightFor(
                                width: 40,
                                height: 36,
                              ),
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Icons.swap_horiz_rounded,
                                color: t.isDark ? t.accent : t.textPrimary,
                                size: 18,
                              ),
                              onPressed: () {
                                setState(() {
                                  _selectedSlideIndex =
                                      (_selectedSlideIndex + 1) %
                                      _availableSlides.length;
                                  _sharpnessScore =
                                      double.tryParse(
                                        _availableSlides[_selectedSlideIndex]['sharpness']!,
                                      ) ??
                                      85.0;
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Horizontal Zoom Segmented Pill inside bottom of viewfinder
                    Positioned(
                      bottom: 34,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: t.surface.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: t.inkBorder, width: 1.4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _zoomButton(t, '1.0x', 1.0),
                              _zoomButton(t, '2.0x', 2.0),
                              _zoomButton(t, '4.0x', 4.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Filmstrip (shown only once fields are captured)
          if (activeSession.images.isNotEmpty)
            FilmstripView(
              images: activeSession.images,
              onImageSelected: (image) {
                context.push('/session/${activeSession.id}/image/${image.id}');
              },
              onAddField: () => _triggerCapture(activeSession),
            ),

          // Crisp Shutter Action Bar (cleared cleanly above FloatingNavBar)
          Container(
            padding: EdgeInsets.fromLTRB(
              18,
              12,
              18,
              (widget.sessionId == null ? 98.0 : 16.0) +
                  MediaQuery.viewPaddingOf(context).bottom,
            ),
            decoration: BoxDecoration(
              color: t.surface,
              border: Border(top: BorderSide(color: t.inkBorder, width: 1.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isCameraInitialized ? 'CAMERAX' : 'CALIBRATION',
                        style: AppTypography.label(t.textMuted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isCameraInitialized
                            ? '${_currentZoomLevel.toStringAsFixed(1)}x • $lensLabel'
                            : currentSlide['name']!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(
                          t.textPrimary,
                        ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _isCapturing
                        ? null
                        : () => _triggerCapture(activeSession),
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: t.inkBorder, width: 2.5),
                        color: Colors.transparent,
                      ),
                      child: Center(
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isCapturing ? t.textMuted : t.accent,
                          ),
                          child: _isCapturing
                              ? Padding(
                                  padding: const EdgeInsets.all(13),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: t.onAccent,
                                  ),
                                )
                              : Icon(Icons.camera, color: t.onAccent, size: 24),
                        ),
                      ),
                    ),
                  ),
                ),

                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: FilledButton.tonal(
                        onPressed: () =>
                            context.push('/session/${activeSession.id}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: t.pillSurface,
                          foregroundColor: t.textPrimary,
                          side: BorderSide(color: t.inkBorder, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.checklist_rounded,
                              size: 16,
                              color: t.isDark ? t.accent : t.textPrimary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'REVIEW (${activeSession.images.length})',
                              style: AppTypography.technicalMono(
                                t.textPrimary,
                                fontSize: 10.5,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingControlGroup(
    AppTokens t, {
    required List<Widget> children,
  }) {
    return Container(
      width: 42,
      decoration: BoxDecoration(
        color: t.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.inkBorder, width: 1.5),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }

  Widget _zoomButton(AppTokens t, String label, double zoom) {
    final isSelected = _currentZoomLevel == zoom;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _setZoom(zoom),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? t.pillSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? t.inkBorder : Colors.transparent,
            width: 1.3,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.technicalMono(
            isSelected
                ? (t.isDark ? t.accent : t.textPrimary)
                : t.textSecondary,
            fontSize: 11,
            weight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
