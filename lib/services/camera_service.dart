
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

typedef CameraFrameCallback = void Function(CameraImage image);

class CameraService {
  CameraController? _controller;
  CameraFrameCallback? _frameCallback;

  bool _isCapturing = false;
  bool _isDisposed = false;

  Future<void>? _initializationFuture;
  Completer<void>? _captureCompleter;

  CameraController? get controller => _controller;

  bool get isInitialized =>
      !_isDisposed &&
      _controller != null &&
      _controller!.value.isInitialized;

  bool get isStreaming =>
      isInitialized && _controller!.value.isStreamingImages;

  Future<void> initialize() async {
    if (_isDisposed) {
      throw Exception('Camera service is disposed');
    }

    if (isInitialized) return;

    if (_initializationFuture != null) {
      await _initializationFuture;
      return;
    }

    final future = _initializeInternal();
    _initializationFuture = future;

    try {
      await future;
    } finally {
      _initializationFuture = null;
    }
  }

  Future<void> _initializeInternal() async {
    CameraController? newController;

    try {
      final permission = await Permission.camera.request();

      if (_isDisposed) {
        throw Exception('Camera service was disposed');
      }

      if (!permission.isGranted) {
        throw Exception('Camera permission denied');
      }

      final cameras = await availableCameras();

      if (_isDisposed) {
        throw Exception('Camera service was disposed');
      }

      if (cameras.isEmpty) {
        throw Exception('No camera available');
      }

      final backCamera = cameras.firstWhere(
        (camera) =>
            camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      newController = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      _controller = newController;

      await newController.initialize();

      if (_isDisposed) {
        throw Exception('Camera service was disposed');
      }
    } catch (e) {
      if (newController != null) {
        if (identical(_controller, newController)) {
          _controller = null;
        }

        await newController.dispose();
      }

      rethrow;
    }
  }

  Future<void> startImageStream(
    CameraFrameCallback onFrame,
  ) async {
    if (!isInitialized) {
      throw Exception('Camera is not initialized');
    }

    if (_isCapturing) {
      throw Exception('Camera is capturing an image');
    }

    _frameCallback = onFrame;

    if (isStreaming) return;

    final activeController = _controller!;

    await activeController.startImageStream((image) {
      if (!_isDisposed &&
          !_isCapturing &&
          identical(_controller, activeController)) {
        _frameCallback?.call(image);
      }
    });

    if (_isDisposed ||
        !identical(_controller, activeController)) {
      if (activeController.value.isStreamingImages) {
        await activeController.stopImageStream();
      }

      throw Exception('Camera service was disposed');
    }
  }

  Future<void> stopImageStream({
    bool clearCallback = true,
  }) async {
    final activeController = _controller;

    if (activeController != null &&
        activeController.value.isInitialized &&
        activeController.value.isStreamingImages) {
      await activeController.stopImageStream();
    }

    if (clearCallback) {
      _frameCallback = null;
    }
  }

  Future<String> captureImage() async {
    if (!isInitialized) {
      throw Exception('Camera is not initialized');
    }

    final activeController = _controller!;

    if (_isCapturing ||
        activeController.value.isTakingPicture) {
      throw Exception('Camera is already capturing');
    }

    final restartStream = isStreaming;

    _isCapturing = true;
    _captureCompleter = Completer<void>();

    try {
      if (restartStream) {
        await stopImageStream(clearCallback: false);
      }

      if (_isDisposed || !isInitialized) {
        throw Exception('Camera is no longer available');
      }

      final image = await activeController.takePicture();

      if (_isDisposed) {
        throw Exception('Camera service was disposed');
      }

      return image.path;
    } finally {
      _isCapturing = false;

      if (!_isDisposed &&
          restartStream &&
          isInitialized &&
          identical(_controller, activeController) &&
          _frameCallback != null) {
        await startImageStream(_frameCallback!);
      }

      _captureCompleter?.complete();
      _captureCompleter = null;
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;

    // Wait for initialization to finish.
    final initialization = _initializationFuture;

    if (initialization != null) {
      try {
        await initialization;
      } catch (_) {
        // Initialization may fail during disposal.
      }
    }

    // Wait for image capture to finish.
    final capture = _captureCompleter;

    if (capture != null) {
      await capture.future;
    }

    final oldController = _controller;

    _frameCallback = null;
    _controller = null;

    await oldController?.dispose();
  }
}
