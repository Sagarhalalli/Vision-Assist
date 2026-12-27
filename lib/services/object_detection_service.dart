
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:object_detection/object_detection.dart';

class ObjectDetectionService {
  ObjectDetector? _detector;

  bool _isInitializing = false;
  bool _isProcessing = false;
  bool _isDisposed = false;

  Completer<void>? _processingCompleter;

  bool get isInitialized => _detector != null && !_isDisposed;

  bool get isProcessing => _isProcessing;

  Future<void> initialize() async {
    if (isInitialized) return;

    if (_isDisposed) {
      throw Exception('Object detection service is disposed');
    }

    if (_isInitializing) {
      throw Exception('Object detector is already initializing');
    }

    _isInitializing = true;

    try {
      final detector = await ObjectDetector.create();

      if (_isDisposed) {
        await detector.dispose();
        return;
      }

      _detector = detector;
    } catch (e) {
      _detector = null;
      throw Exception('Detector initialization failed: $e');
    } finally {
      _isInitializing = false;
    }
  }

  Future<List<DetectedObject>?> detectFrame(
    CameraImage image, {
    CameraFrameRotation? rotation,
  }) async {
    if (!isInitialized || _isProcessing || _isDisposed) {
      return null;
    }

    final detector = _detector;
    if (detector == null) return null;

    _isProcessing = true;
    _processingCompleter = Completer<void>();

    try {
      final results = await detector.detectFromCameraImage(
        image,
        rotation: rotation,
        options: const ObjectDetectorOptions(
          scoreThreshold: 0.45,
          maxResults: 10,
        ),
        maxDim: 640,
      );

      if (_isDisposed) return null;

      return results;
    } catch (e) {
      throw Exception('Object detection failed: $e');
    } finally {
      _isProcessing = false;
      _processingCompleter?.complete();
      _processingCompleter = null;
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;

    if (_isProcessing && _processingCompleter != null) {
      await _processingCompleter!.future;
    }

    final detector = _detector;
    _detector = null;

    await detector?.dispose();
  }
}
