
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:object_detection/object_detection.dart';

import '../services/camera_service.dart';
import '../services/ocr_service.dart';
import '../services/scene_service.dart';
import '../services/tts_service.dart';
import '../services/speech_service.dart';
import '../services/settings_service.dart';
import '../services/voice_command_parser.dart';
import '../services/object_detection_service.dart';
import '../services/object_distance_service.dart';
import '../services/obstacle_alert_service.dart';

class AssistantViewModel extends ChangeNotifier {
  final CameraService _camera = CameraService();
  final OcrService _ocr = OcrService();
  final SceneService _scene = SceneService();
  final TtsService _tts = TtsService();
  final SpeechService _speech = SpeechService();
  final SettingsService _settings = SettingsService();

  final ObjectDetectionService _objectDetection =
      ObjectDetectionService();

  final ObjectDistanceService _distanceService =
      ObjectDistanceService();

  final ObstacleAlertService _obstacleAlerts =
      ObstacleAlertService();

  final VoiceCommandParser _parser = VoiceCommandParser();

  String result = '';
  String status = 'Initializing Vision Assist...';
  String lastResult = '';

  List<DetectedObject> detectedObjects = [];
  List<DistanceEstimate?> detectedDistances = [];

  String? obstacleWarning;
  bool isCriticalWarning = false;

  bool hapticEnabled = true;

  bool isLoading = false;
  bool isReady = false;
  bool isListening = false;
  bool showSettings = false;
  bool isDetectionActive = false;

  bool _disposed = false;
  bool _initializing = false;
  bool _servicesDisposed = false;
  bool _detectionErrorShown = false;
  bool _isAnnouncingObstacle = false;

  CameraController? get cameraController => _camera.controller;

  String get detectionSummary {
    if (detectedObjects.isEmpty) {
      return 'Looking for objects...';
    }

    final descriptions = <String>[];

    for (int i = 0; i < detectedObjects.length; i++) {
      final object = detectedObjects[i];

      final distance = i < detectedDistances.length
          ? detectedDistances[i]
          : null;

      String description =
          '${object.categoryName} '
          '${(object.score * 100).round()}%';

      if (distance != null) {
        description += ' • ~${distance.label}';
      }

      descriptions.add(description);
    }

    return descriptions.join('\n');
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // INITIALIZATION
  Future<void> initialize() async {
    if (_initializing || isReady || _disposed) return;

    _initializing = true;

    status = 'Preparing your assistant...';
    _notify();

    try {
      await _tts.initialize();

      if (_disposed) return;

      final rate = await _settings.getSpeechRate();
      final language = await _settings.getLanguage();
      final volume = await _settings.getSpeechVolume();

      hapticEnabled = await _settings.getHapticEnabled();

      if (_disposed) return;

      await _tts.setSpeechRate(rate);
      await _tts.setLanguage(language);
      await _speech.setLanguage(language);
      await _tts.setVolume(volume);

      if (_disposed) return;

      final speechAvailable = await _speech.initialize();

      if (_disposed) return;

      await _camera.initialize();

      if (_disposed) return;

      status = 'Loading object detection...';
      _notify();

      await _objectDetection.initialize();

      if (_disposed) return;

      await startDetection();

      if (_disposed) return;

      if (!isDetectionActive) {
        throw Exception('Live detection could not start');
      }

      isReady = true;

      status = speechAvailable
          ? 'Vision Assist is ready'
          : 'Ready. Voice recognition unavailable';
    } catch (e) {
      debugPrint('Initialization error: $e');

      if (!_disposed) {
        isReady = false;
        isDetectionActive = false;

        status =
            'Initialization failed. Check permissions and model setup.';
      }
    } finally {
      _initializing = false;
      _notify();
    }
  }

  // START OBJECT DETECTION
  Future<void> startDetection() async {
    if (_disposed ||
        _servicesDisposed ||
        isDetectionActive) {
      return;
    }

    if (!_camera.isInitialized) return;
    if (!_objectDetection.isInitialized) return;

    try {
      await _camera.startImageStream(_processCameraFrame);

      if (_disposed) return;

      isDetectionActive = true;
      _detectionErrorShown = false;

      obstacleWarning = null;
      isCriticalWarning = false;

      _obstacleAlerts.reset();

      status = 'Live object detection active';

      _notify();
    } catch (e) {
      debugPrint('Detection start error: $e');

      if (!_disposed) {
        status = 'Could not start live detection';
        _notify();
      }
    }
  }

  // STOP OBJECT DETECTION
  Future<void> stopDetection() async {
    if (_disposed) return;

    try {
      await _camera.stopImageStream();
    } catch (e) {
      debugPrint('Detection stop error: $e');
    }

    if (_disposed) return;

    isDetectionActive = false;

    detectedObjects = [];
    detectedDistances = [];

    obstacleWarning = null;
    isCriticalWarning = false;

    _obstacleAlerts.reset();

    status = 'Live detection stopped';

    _notify();
  }

  // CLEAR WARNING
  void clearObstacleWarning() {
    if (_disposed) return;

    obstacleWarning = null;
    isCriticalWarning = false;

    _notify();
  }

  // PROCESS CAMERA FRAMES
  Future<void> _processCameraFrame(CameraImage image) async {
    if (_disposed ||
        !isDetectionActive ||
        isLoading) {
      return;
    }

    try {
      final controller = _camera.controller;

      if (controller == null ||
          !controller.value.isInitialized) {
        return;
      }

      final cameraDescription = controller.description;

      final rotation = rotationForFrame(
        width: image.width,
        height: image.height,
        sensorOrientation:
            cameraDescription.sensorOrientation,
        isFrontCamera:
            cameraDescription.lensDirection ==
                CameraLensDirection.front,
        deviceOrientation:
            controller.value.deviceOrientation,
      );

      final detections =
          await _objectDetection.detectFrame(
        image,
        rotation: rotation,
      );

      if (_disposed ||
          !isDetectionActive ||
          isLoading ||
          detections == null) {
        return;
      }

      detectedObjects = detections;

      detectedDistances = detections
          .map((object) => _distanceService.estimate(object))
          .toList();

      _notify();

      await _checkObstacleWarnings();
    } catch (e) {
      debugPrint('Frame detection error: $e');

      if (!_detectionErrorShown && !_disposed) {
        _detectionErrorShown = true;

        status = 'Live detection encountered a problem';

        _notify();
      }
    }
  }

  // CHECK OBSTACLE WARNINGS
  Future<void> _checkObstacleWarnings() async {
    if (_disposed ||
        !isDetectionActive ||
        isLoading ||
        isListening ||
        _isAnnouncingObstacle) {
      return;
    }

    final indices = List<int>.generate(
      detectedObjects.length,
      (index) => index,
    );

    indices.sort((a, b) {
      final distanceA =
          detectedDistances[a]?.meters ?? double.infinity;

      final distanceB =
          detectedDistances[b]?.meters ?? double.infinity;

      final criticalA =
          distanceA <= ObstacleAlertService.criticalDistance;

      final criticalB =
          distanceB <= ObstacleAlertService.criticalDistance;

      if (criticalA != criticalB) {
        return criticalA ? -1 : 1;
      }

      return distanceA.compareTo(distanceB);
    });

    for (final index in indices) {
      if (_disposed) return;

      final object = detectedObjects[index];
      final distance = detectedDistances[index];

      final warning = _obstacleAlerts.checkForWarning(
        objectName: object.categoryName,
        confidence: object.score,
        distance: distance,
      );

      if (warning != null) {
        await _announceObstacleWarning(
          warning,
          critical: distance != null &&
              distance.meters <=
                  ObstacleAlertService.criticalDistance,
        );

        break;
      }
    }
  }

  // OBSTACLE WARNING AND HAPTIC FEEDBACK
  Future<void> _announceObstacleWarning(
    String warning, {
    required bool critical,
  }) async {
    if (_disposed || _isAnnouncingObstacle) return;

    _isAnnouncingObstacle = true;

    obstacleWarning = warning;
    isCriticalWarning = critical;

    _notify();

    try {
      if (hapticEnabled) {
        try {
          if (critical) {
            await HapticFeedback.heavyImpact();
          } else {
            await HapticFeedback.mediumImpact();
          }
        } catch (e) {
          debugPrint('Haptic feedback error: $e');
        }
      }

      if (_disposed) return;

      await _tts.speak(warning);
    } catch (e) {
      debugPrint('Obstacle announcement error: $e');
    } finally {
      _isAnnouncingObstacle = false;
    }
  }

  // READ TEXT
  Future<void> readText() async {
    await _perform(() async {
      final path = await _camera.captureImage();

      if (_disposed) return;

      final text = await _ocr.extractText(path);

      if (_disposed) return;

      if (text.trim().isEmpty) {
        throw Exception('No text found in image');
      }

      result = text;
      lastResult = text;

      await _tts.speak(text);
    }, 'Reading text...');
  }

  // DESCRIBE SURROUNDINGS
  Future<void> describeScene() async {
    await _perform(() async {
      final path = await _camera.captureImage();

      if (_disposed) return;

      final description =
          await _scene.describeScene(path);

      if (_disposed) return;

      if (description.trim().isEmpty) {
        throw Exception('No scene description available');
      }

      result = description;
      lastResult = description;

      await _tts.speak(description);
    }, 'Analyzing surroundings...');
  }

  // VOICE ASSISTANT
  Future<void> startVoiceAssistant() async {
    if (!isReady ||
        isLoading ||
        isListening ||
        _disposed) {
      return;
    }

    if (_isAnnouncingObstacle) {
      await _tts.stop();
      _isAnnouncingObstacle = false;
    }

    if (_disposed) return;

    isListening = true;
    status = 'Listening for your command...';
    _notify();

    try {
      await _speech.startListening(
        (words) async {
          if (_disposed) return;

          isListening = false;
          _notify();

          await executeCommand(words);
        },
        onListeningChanged: (listening) {
          if (_disposed) return;

          isListening = listening;
          _notify();
        },
        onError: (error) {
          if (_disposed) return;

          isListening = false;
          status = 'Voice recognition error: $error';
          _notify();
        },
      );
    } catch (e) {
      debugPrint('Voice assistant error: $e');

      if (!_disposed) {
        isListening = false;
        status = 'Could not start voice recognition';
        _notify();
      }
    }
  }

  // EXECUTE VOICE COMMANDS
  Future<void> executeCommand(String words) async {
    if (_disposed) return;

    switch (_parser.parse(words)) {
      case VoiceCommand.startDetection:
        await startDetection();
        break;

      case VoiceCommand.stopDetection:
        await stopDetection();
        break;

      case VoiceCommand.readText:
        await readText();
        break;

      case VoiceCommand.describeScene:
        await describeScene();
        break;

      case VoiceCommand.stop:
        await _tts.stop();
        await _speech.stopListening();

        if (_disposed) return;

        isListening = false;
        _isAnnouncingObstacle = false;

        status = 'Assistant stopped';

        _notify();
        break;

      case VoiceCommand.repeat:
        if (lastResult.isNotEmpty) {
          await _tts.speak(lastResult);

          if (_disposed) return;

          status = 'Repeating previous result';
        } else {
          status = 'Nothing to repeat yet';
        }

        _notify();
        break;

      case VoiceCommand.openSettings:
        showSettings = true;
        status = 'Settings requested';

        _notify();
        break;

      case VoiceCommand.unknown:
        status = 'Command not recognized';

        _notify();

        await _tts.speak(
          'Sorry, I did not understand that command.',
        );
        break;
    }
  }

  // COMMON OPERATION HANDLER
  Future<void> _perform(
    Future<void> Function() action,
    String loadingMessage,
  ) async {
    if (!isReady ||
        isLoading ||
        _disposed ||
        _servicesDisposed) {
      return;
    }

    isLoading = true;

    status = loadingMessage;
    _notify();

    try {
      if (_isAnnouncingObstacle) {
        await _tts.stop();
        _isAnnouncingObstacle = false;
      }

      if (_disposed) return;

      await action();

      if (_disposed) return;

      status = 'Completed successfully';
    } catch (e) {
      debugPrint('Assistant operation error: $e');

      if (!_disposed) {
        status = 'Unable to complete the operation';

        result = 'Something went wrong. Please try again.';

        try {
          await _tts.speak(
            'Sorry, something went wrong. Please try again.',
          );
        } catch (speechError) {
          debugPrint(
            'Error speaking failure message: $speechError',
          );
        }
      }
    } finally {
      isLoading = false;
      _notify();
    }
  }

  // SETTINGS
  Future<void> updateSpeechRate(double rate) async {
    if (_disposed) return;

    await _settings.setSpeechRate(rate);
    await _tts.setSpeechRate(rate);
  }

  Future<void> updateLanguage(String language) async {
    if (_disposed) return;

    await _settings.setLanguage(language);

    await _tts.setLanguage(language);
    await _speech.setLanguage(language);
  }

  Future<void> updateVolume(double volume) async {
    if (_disposed) return;

    await _settings.setSpeechVolume(volume);
    await _tts.setVolume(volume);
  }

  // HAPTIC SETTING
  Future<void> updateHaptic(bool enabled) async {
    if (_disposed) return;

    hapticEnabled = enabled;

    await _settings.setHapticEnabled(enabled);

    _notify();
  }

  Future<void> closeSettings() async {
    if (_disposed) return;

    showSettings = false;
    _notify();
  }

  // RESOURCE CLEANUP
  Future<void> disposeServices() async {
    if (_servicesDisposed) return;

    _servicesDisposed = true;
    isDetectionActive = false;

    try {
      await _camera.stopImageStream();
    } catch (e) {
      debugPrint('Camera stream cleanup error: $e');
    }

    try {
      await _speech.dispose();
    } catch (e) {
      debugPrint('Speech cleanup error: $e');
    }

    try {
      await _tts.dispose();
    } catch (e) {
      debugPrint('TTS cleanup error: $e');
    }

    try {
      await _camera.dispose();
    } catch (e) {
      debugPrint('Camera cleanup error: $e');
    }

    try {
      await _objectDetection.dispose();
    } catch (e) {
      debugPrint('Detector cleanup error: $e');
    }

    try {
      await _ocr.close();
    } catch (e) {
      debugPrint('OCR cleanup error: $e');
    }

    try {
      await _scene.close();
    } catch (e) {
      debugPrint('Scene cleanup error: $e');
    }
  }

  @override
  void dispose() {
    _disposed = true;

    unawaited(disposeServices());

    super.dispose();
  }
}
