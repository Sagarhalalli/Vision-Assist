import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();

  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool _isDisposed = false;

  Future<void>? _initializationFuture;

  bool get isSpeaking => _isSpeaking;

  Future<void> initialize() async {
    if (_isDisposed) {
      throw Exception('TTS service is disposed');
    }

    if (_isInitialized) return;

    if (_initializationFuture != null) {
      return _initializationFuture;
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
    try {
      _tts.setStartHandler(() {
        if (!_isDisposed) {
          _isSpeaking = true;
        }
      });

      _tts.setCompletionHandler(() {
        _isSpeaking = false;
      });

      _tts.setCancelHandler(() {
        _isSpeaking = false;
      });

      _tts.setErrorHandler((message) {
        _isSpeaking = false;
      });

      await _tts.setLanguage('en-IN');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);

      if (_isDisposed) return;

      _isInitialized = true;
    } catch (e) {
      _isInitialized = false;
      _isSpeaking = false;

      throw Exception('TTS initialization failed: $e');
    }
  }

  Future<void> speak(String text) async {
    final message = text.trim();

    if (message.isEmpty || _isDisposed) return;

    if (!_isInitialized) {
      await initialize();
    }

    if (_isDisposed) return;

    try {
      await stop();

      if (_isDisposed) return;

      final result = await _tts.speak(message);

      if (result == 0) {
        _isSpeaking = false;
      }
    } catch (e) {
      _isSpeaking = false;

      throw Exception('Speech playback failed: $e');
    }
  }

  Future<void> pause() async {
    if (!_isInitialized || _isDisposed) return;

    try {
      await _tts.pause();
    } finally {
      _isSpeaking = false;
    }
  }

  Future<void> stop() async {
    if (!_isInitialized || _isDisposed) return;

    try {
      await _tts.stop();
    } finally {
      _isSpeaking = false;
    }
  }

  Future<void> setSpeechRate(double rate) async {
    if (_isDisposed) return;

    if (!_isInitialized) {
      await initialize();
    }

    if (_isDisposed) return;

    final safeRate = rate.clamp(0.1, 1.0).toDouble();

    await _tts.setSpeechRate(safeRate);
  }

  Future<void> setLanguage(String language) async {
    if (language.trim().isEmpty) {
      throw ArgumentError('Language cannot be empty');
    }

    if (_isDisposed) return;

    if (!_isInitialized) {
      await initialize();
    }

    if (_isDisposed) return;

    await _tts.setLanguage(language);
  }

  Future<void> setVolume(double volume) async {
    if (_isDisposed) return;

    if (!_isInitialized) {
      await initialize();
    }

    if (_isDisposed) return;

    final safeVolume = volume.clamp(0.0, 1.0).toDouble();

    await _tts.setVolume(safeVolume);
  }

  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;

    try {
      await _tts.stop();
    } catch (_) {
      // Ignore errors during cleanup.
    }

    _isSpeaking = false;
    _isInitialized = false;
  }
}