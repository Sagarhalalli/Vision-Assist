
import 'dart:async';
import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  bool _isClosed = false;
  bool _isProcessing = false;

  Completer<void>? _processingCompleter;

  Future<String> extractText(String imagePath) async {
    if (_isClosed) {
      throw Exception('Text recognition service is closed');
    }

    if (_isProcessing) {
      throw Exception('Text recognition is already processing');
    }

    if (imagePath.trim().isEmpty) {
      throw Exception('Image path is empty');
    }

    _isProcessing = true;
    _processingCompleter = Completer<void>();

    try {
      final imageFile = File(imagePath);

      if (!await imageFile.exists()) {
        throw Exception('Image file not found');
      }

      if (await imageFile.length() == 0) {
        throw Exception('Image file is empty');
      }

      if (_isClosed) {
        throw Exception('Text recognition service is closed');
      }

      final inputImage = InputImage.fromFilePath(imagePath);

      final result = await _recognizer.processImage(inputImage);

      if (_isClosed) {
        throw Exception('Text recognition service was closed');
      }

      final extractedText = result.text.trim();

      if (extractedText.isEmpty) {
        return 'No readable text found. '
            'Try improving the lighting or moving the camera closer.';
      }

      return _formatExtractedText(extractedText);
    } catch (e) {
      throw Exception('Text recognition failed: $e');
    } finally {
      _isProcessing = false;
      _processingCompleter?.complete();
      _processingCompleter = null;
    }
  }

  String _formatExtractedText(String text) {
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      return 'No readable text found.';
    }

    return lines.join('\n');
  }

  Future<void> close() async {
    if (_isClosed) return;

    _isClosed = true;

    if (_isProcessing && _processingCompleter != null) {
      await _processingCompleter!.future;
    }

    await _recognizer.close();
  }
}
