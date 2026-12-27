
import 'package:material_ui/material_ui.dart';
import 'package:camera/camera.dart';

import '../viewmodels/assistant_view_model.dart';
import '../services/settings_service.dart';
import '../widgets/detection_overlay.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late AssistantViewModel viewModel;

  final SettingsService _settings = SettingsService();

  double _fontSize = 16.0;
  bool _highContrast = false;
  bool _settingsRouteOpen = false;
  bool _cameraActionInProgress = false;

  static const Color blue = Color(0xFF3987FF);
  static const Color cyan = Color(0xFF35D5E8);

  Color get background =>
      _highContrast ? Colors.black : const Color(0xFF080F1E);

  Color get surface =>
      _highContrast ? const Color(0xFF080808) : const Color(0xFF111D32);

  Color get borderColor =>
      _highContrast ? Colors.white70 : Colors.white10;

  @override
  void initState() {
    super.initState();

    viewModel = AssistantViewModel();
    viewModel.addListener(_handleViewModelChanges);

    _loadAccessibilitySettings();
    viewModel.initialize();
  }

  Future<void> _loadAccessibilitySettings() async {
    try {
      final fontSize = await _settings.getFontSize();
      final highContrast = await _settings.getHighContrast();

      if (!mounted) return;

      setState(() {
        _fontSize = fontSize;
        _highContrast = highContrast;
      });
    } catch (e) {
      debugPrint('Accessibility settings error: $e');
    }
  }

  void _handleViewModelChanges() {
    if (viewModel.showSettings && !_settingsRouteOpen) {
      _openSettings();
    }
  }

  Future<void> _openSettings() async {
    if (_settingsRouteOpen || !mounted) return;

    _settingsRouteOpen = true;

    try {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SettingsScreen(
            viewModel: viewModel,
          ),
        ),
      );
    } finally {
      _settingsRouteOpen = false;

      if (mounted) {
        if (viewModel.showSettings) {
          await viewModel.closeSettings();
        }

        await _loadAccessibilitySettings();
      }
    }
  }

  Future<void> _toggleDetection() async {
    if (_cameraActionInProgress ||
        viewModel.isLoading ||
        viewModel.cameraController == null) {
      return;
    }

    setState(() {
      _cameraActionInProgress = true;
    });

    try {
      if (viewModel.isDetectionActive) {
        await viewModel.stopDetection();
      } else {
        await viewModel.startDetection();
      }
    } catch (e) {
      debugPrint('Camera action error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _cameraActionInProgress = false;
        });
      }
    }
  }

  @override
  void dispose() {
    viewModel.removeListener(_handleViewModelChanges);
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, child) {
        final camera = viewModel.cameraController;

        final cameraReady =
            camera != null && camera.value.isInitialized;

        final isBusy =
            viewModel.isLoading || _cameraActionInProgress;

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              (_fontSize / 16.0).clamp(0.875, 1.5),
            ),
          ),
          child: Scaffold(
            backgroundColor: background,
            appBar: _buildAppBar(),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIntroduction(),
                    const SizedBox(height: 25),
                    _buildCameraHeader(cameraReady),
                    const SizedBox(height: 12),
                    _buildCameraPreview(camera, cameraReady),
                    const SizedBox(height: 14),
                    _buildDetectionButton(cameraReady, isBusy),
                    const SizedBox(height: 16),
                    _buildDetectionResults(),
                    _buildObstacleWarning(),
                    const SizedBox(height: 20),
                    _buildStatusCard(),
                    const SizedBox(height: 28),
                    _buildFeatureHeading(),
                    const SizedBox(height: 15),
                    _buildFeatureCards(isBusy),
                    const SizedBox(height: 14),
                    _buildVoiceAssistant(isBusy),
                    const SizedBox(height: 14),
                    _buildStopButton(),
                    _buildAssistantResult(),
                    const SizedBox(height: 30),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // APP BAR
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: background,
      elevation: 0,
      titleSpacing: 22,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [blue, cyan],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.remove_red_eye_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VISION ASSIST',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: Colors.white,
                ),
              ),
              Text(
                'YOUR SMART COMPANION',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.5,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Open settings',
          onPressed: _openSettings,
          icon: const Icon(
            Icons.settings_outlined,
            color: Colors.white,
            size: 27,
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  // INTRODUCTION
  Widget _buildIntroduction() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'See the world.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Your personal AI-powered visual assistant.',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  // CAMERA HEADER
  Widget _buildCameraHeader(bool cameraReady) {
    final active = viewModel.isDetectionActive;

    final Color indicatorColor = active
        ? Colors.greenAccent
        : cameraReady
            ? cyan
            : Colors.orangeAccent;

    final String label = active
        ? 'LIVE'
        : cameraReady
            ? 'READY'
            : 'CONNECTING';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'CAMERA VIEW',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: indicatorColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: indicatorColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // CAMERA PREVIEW
  Widget _buildCameraPreview(
    CameraController? camera,
    bool cameraReady,
  ) {
    return Container(
      height: 300,
      width: double.infinity,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (cameraReady && camera != null) ...[
            CameraPreview(camera),
            DetectionOverlay(
              detections: viewModel.detectedObjects,
              isFrontCamera:
                  camera.description.lensDirection ==
                      CameraLensDirection.front,
            ),
          ] else
            _buildCameraPlaceholder(),

          Positioned(
            top: 14,
            left: 14,
            child: _cameraLabel(),
          ),

          Positioned(
            top: 14,
            right: 14,
            child: _objectCountLabel(),
          ),

          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _cameraBottomMessage(),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.camera_alt_outlined,
            size: 55,
            color: Colors.white70,
          ),
          const SizedBox(height: 12),
          const Text(
            'Preparing your camera...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 15),
          if (!viewModel.isReady)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cyan,
              ),
            ),
        ],
      ),
    );
  }

  Widget _cameraLabel() {
    return _smallCameraBadge(
      icon: Icons.videocam,
      text: viewModel.isDetectionActive
          ? 'LIVE DETECTION'
          : 'CAMERA PREVIEW',
    );
  }

  Widget _objectCountLabel() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${viewModel.detectedObjects.length} OBJECTS',
        style: const TextStyle(
          color: cyan,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _smallCameraBadge({
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: cyan, size: 16),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cameraBottomMessage() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black87,
          ],
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.center_focus_strong,
            color: cyan,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              viewModel.isDetectionActive
                  ? 'Scanning your surroundings...'
                  : 'Point your camera at an object',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // DETECTION BUTTON
  Widget _buildDetectionButton(
    bool cameraReady,
    bool isBusy,
  ) {
    final active = viewModel.isDetectionActive;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: !cameraReady || isBusy
            ? null
            : _toggleDetection,
        icon: isBusy
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(
                active
                    ? Icons.pause_circle_outline
                    : Icons.radar,
              ),
        label: Text(
          isBusy
              ? 'PLEASE WAIT...'
              : active
                  ? 'STOP LIVE DETECTION'
                  : 'START LIVE DETECTION',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              active ? Colors.redAccent : blue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.white12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  // DETECTION RESULTS
  Widget _buildDetectionResults() {
    final objects = viewModel.detectedObjects;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: viewModel.isDetectionActive
              ? cyan.withValues(alpha: 0.6)
              : borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.radar,
                color: cyan,
                size: 22,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'OBJECT DETECTION',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Text(
                viewModel.isDetectionActive
                    ? 'ACTIVE'
                    : 'INACTIVE',
                style: TextStyle(
                  color: viewModel.isDetectionActive
                      ? Colors.greenAccent
                      : Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (objects.isEmpty)
            const Text(
              'No objects detected yet. Start live detection and point your camera at nearby objects.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                height: 1.5,
              ),
            )
          else
            ...List.generate(
              objects.length,
              (index) => _buildObjectItem(index),
            ),
          if (objects.isNotEmpty)
            const Text(
              'Distance values are approximate estimates.',
              style: TextStyle(
                color: Colors.orangeAccent,
                fontSize: 10,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildObjectItem(int index) {
    final object = viewModel.detectedObjects[index];

    final distance =
        index < viewModel.detectedDistances.length
            ? viewModel.detectedDistances[index]
            : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: blue.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.visibility,
              color: cyan,
              size: 19,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  object.categoryName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Confidence: ${(object.score * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (distance != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'EST. DISTANCE',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                  ),
                ),
                Text(
                  distance.label,
                  style: const TextStyle(
                    color: cyan,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // OBSTACLE WARNING
  Widget _buildObstacleWarning() {
    if (viewModel.obstacleWarning == null) {
      return const SizedBox.shrink();
    }

    final critical = viewModel.isCriticalWarning;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: critical
              ? const Color(0xFF350000)
              : const Color(0xFF352000),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: critical
                ? Colors.redAccent
                : Colors.orangeAccent,
          ),
        ),
        child: Row(
          children: [
            Icon(
              critical
                  ? Icons.warning_rounded
                  : Icons.error_outline_rounded,
              color: critical
                  ? Colors.redAccent
                  : Colors.orangeAccent,
              size: 27,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    critical
                        ? 'CRITICAL WARNING'
                        : 'OBSTACLE NEARBY',
                    style: TextStyle(
                      color: critical
                          ? Colors.redAccent
                          : Colors.orangeAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    viewModel.obstacleWarning!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Dismiss warning',
              onPressed: viewModel.clearObstacleWarning,
              icon: const Icon(
                Icons.close,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ASSISTANT STATUS
  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            color: cyan,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ASSISTANT STATUS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  viewModel.status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          if (viewModel.isLoading ||
              _cameraActionInProgress)
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cyan,
              ),
            ),
        ],
      ),
    );
  }

  // FEATURE HEADING
  Widget _buildFeatureHeading() {
    return const Text(
      'WHAT WOULD YOU LIKE TO DO?',
      style: TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.4,
      ),
    );
  }

  // FEATURE CARDS
  Widget _buildFeatureCards(bool isBusy) {
    return Row(
      children: [
        Expanded(
          child: _featureCard(
            title: 'Read Text',
            subtitle: 'Read signs & documents',
            icon: Icons.document_scanner_outlined,
            color: blue,
            onTap: viewModel.readText,
            disabled: isBusy,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: _featureCard(
            title: 'Describe',
            subtitle: 'Understand surroundings',
            icon: Icons.visibility_outlined,
            color: const Color(0xFF13BFA6),
            onTap: viewModel.describeScene,
            disabled: isBusy,
          ),
        ),
      ],
    );
  }

  Widget _featureCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required bool disabled,
  }) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: disabled ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 150),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 27,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // VOICE ASSISTANT
  Widget _buildVoiceAssistant(bool isBusy) {
    return GestureDetector(
      onTap: isBusy
          ? null
          : viewModel.startVoiceAssistant,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 19,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF4938A8),
              Color(0xFF2869C8),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: blue.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(
                viewModel.isListening
                    ? Icons.graphic_eq
                    : Icons.mic_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    viewModel.isListening
                        ? 'Listening to you...'
                        : 'Talk to Vision Assist',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Use your voice to control the assistant',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // STOP SPEAKING
  Widget _buildStopButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton.icon(
        onPressed: () {
          viewModel.executeCommand('stop');
        },
        icon: const Icon(
          Icons.stop_circle_outlined,
          color: Colors.redAccent,
        ),
        label: const Text(
          'STOP SPEAKING',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  // ASSISTANT RESULT
  Widget _buildAssistantResult() {
    if (viewModel.result.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        const Text(
          'ASSISTANT RESULT',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: cyan.withValues(alpha: 0.6),
            ),
          ),
          child: Text(
            viewModel.result,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }

  // FOOTER
  Widget _buildFooter() {
    return const Center(
      child: Text(
        'VISION ASSIST 2.0 • ACCESSIBILITY FOR EVERYONE',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white70,
          fontSize: 10,
          letterSpacing: 1,
        ),
      ),
    );
  }
}
