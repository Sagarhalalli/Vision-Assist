import 'package:speech_to_text/speech_to_text.dart';

class SpeechService {
  final SpeechToText _speech = SpeechToText();

  bool _isAvailable = false;
  bool _isDisposed = false;

  String _localeId = 'en_IN';

  Function(bool)? _onListeningChanged;
  Function(String)? _onSpeechError;

  Future<bool>? _initializationFuture;

  bool get isListening => _speech.isListening;
  bool get isAvailable => _isAvailable;

  Future<bool> initialize() async {
    if (_isDisposed) return false;

    if (_isAvailable) return true;

    if (_initializationFuture != null) {
      return _initializationFuture!;
    }

    final future = _initializeInternal();
    _initializationFuture = future;

    try {
      return await future;
    } finally {
      _initializationFuture = null;
    }
  }

  Future<bool> _initializeInternal() async {
    try {
      _isAvailable = await _speech.initialize(
        onStatus: (status) {
          if (_isDisposed) return;

          if (status == 'listening') {
            _onListeningChanged?.call(true);
          } else if (status == 'done' ||
              status == 'notListening') {
            _onListeningChanged?.call(false);
          }
        },
        onError: (error) {
          if (_isDisposed) return;

          _onListeningChanged?.call(false);
          _onSpeechError?.call(error.errorMsg);
        },
        debugLogging: false,
      );

      if (_isDisposed) return false;

      return _isAvailable;
    } catch (e) {
      _isAvailable = false;
      return false;
    }
  }

  Future<void> setLanguage(String language) async {
    if (language.trim().isEmpty) {
      throw ArgumentError('Language cannot be empty');
    }

    if (_isDisposed) return;

    _localeId = language.replaceAll('-', '_');
  }

  Future<void> startListening(
    Function(String) onResult, {
    Function(bool)? onListeningChanged,
    Function(String)? onError,
  }) async {
    if (_isDisposed) {
      throw Exception('Speech service is disposed');
    }

    _onListeningChanged = onListeningChanged;
    _onSpeechError = onError;

    if (!_isAvailable) {
      final available = await initialize();

      if (!available) {
        _onListeningChanged?.call(false);
        throw Exception('Speech recognition is unavailable');
      }
    }

    if (_isDisposed || _speech.isListening) return;

    try {
      await _speech.listen(
        onResult: (result) {
          if (_isDisposed) return;

          final words = result.recognizedWords.trim();

          if (result.finalResult && words.isNotEmpty) {
            onResult(words);
          }
        },
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 15),
          pauseFor: const Duration(seconds: 3),
          partialResults: false,
          cancelOnError: true,
          listenMode: ListenMode.confirmation,
          localeId: _localeId,
        ),
      );
    } catch (e) {
      _onListeningChanged?.call(false);
      _onSpeechError?.call(e.toString());
      rethrow;
    }
  }

  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }

    _onListeningChanged?.call(false);
  }

  Future<void> cancelListening() async {
    if (_speech.isListening) {
      await _speech.cancel();
    }

    _onListeningChanged?.call(false);
  }

  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;

    try {
      if (_speech.isListening) {
        await _speech.cancel();
      }
    } catch (_) {}

    _isAvailable = false;
    _onListeningChanged = null;
    _onSpeechError = null;
  }
}