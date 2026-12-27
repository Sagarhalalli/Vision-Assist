
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:http/http.dart' as http;

class SceneService {
  static const String _apiKey =
      String.fromEnvironment('GEMINI_API_KEY');

  static const String _model = 'gemini-2.5-flash';

  final ImageLabeler _labeler = ImageLabeler(
    options: ImageLabelerOptions(
      confidenceThreshold: 0.5,
    ),
  );

  bool _isClosed = false;
  bool _isProcessing = false;

  Completer<void>? _processingCompleter;

  Future<String> describeScene(String imagePath) async {
    if (_isClosed) {
      throw Exception('Scene service is closed');
    }

    if (_isProcessing) {
      throw Exception('Scene description is already processing');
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
        throw Exception('Scene service is closed');
      }

      // Try Gemini AI first.
      if (_apiKey.isNotEmpty) {
        try {
          final description =
              await _describeWithGemini(imagePath);

          if (_isClosed) {
            throw Exception('Scene service was closed');
          }

          if (description.trim().isNotEmpty) {
            return description;
          }
        } catch (e) {
          if (_isClosed) rethrow;

          debugPrint('Gemini unavailable: $e');
        }
      }

      if (_isClosed) {
        throw Exception('Scene service was closed');
      }

      // Use offline image labeling as fallback.
      return await _describeOffline(imagePath);
    } catch (e) {
      throw Exception('Scene description failed: $e');
    } finally {
      _isProcessing = false;
      _processingCompleter?.complete();
      _processingCompleter = null;
    }
  }

  Future<String> _describeWithGemini(
    String imagePath,
  ) async {
    final imageBytes = await File(imagePath).readAsBytes();

    if (imageBytes.isEmpty) {
      throw Exception('Image is empty');
    }

    if (_isClosed) {
      throw Exception('Scene service is closed');
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/'
      'models/$_model:generateContent',
    );

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {
                    'text':
                        'Describe this image for a visually impaired '
                        'person. Follow these instructions:\n'
                        '1. Identify important visible objects.\n'
                        '2. Describe positions such as left, right, '
                        'centre, foreground or background only when '
                        'clearly visible.\n'
                        '3. Describe the surrounding environment.\n'
                        '4. Mention possible obstacles only when '
                        'clearly visible.\n'
                        '5. Never invent distances or details.\n'
                        '6. Mention uncertainty when something is unclear.\n'
                        '7. Use simple natural language suitable for '
                        'being spoken aloud.\n'
                        'Keep the description concise and useful.'
                  },
                  {
                    'inline_data': {
                      'mime_type': 'image/jpeg',
                      'data': base64Encode(imageBytes),
                    }
                  }
                ]
              }
            ],
            'generationConfig': {
              'maxOutputTokens': 200,
              'temperature': 0.3,
            }
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (_isClosed) {
      throw Exception('Scene service is closed');
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Gemini API error: ${response.statusCode}',
      );
    }

    final data = jsonDecode(response.body);

    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid Gemini response');
    }

    final candidates = data['candidates'];

    if (candidates is! List || candidates.isEmpty) {
      throw Exception('No description received');
    }

    final firstCandidate = candidates.first;

    if (firstCandidate is! Map) {
      throw Exception('Invalid Gemini candidate');
    }

    final content = firstCandidate['content'];

    if (content is! Map) {
      throw Exception('Invalid Gemini content');
    }

    final parts = content['parts'];

    if (parts is! List || parts.isEmpty) {
      throw Exception('Empty Gemini response');
    }

    final descriptionParts = <String>[];

    for (final part in parts) {
      if (part is Map && part['text'] is String) {
        final text = (part['text'] as String).trim();

        if (text.isNotEmpty) {
          descriptionParts.add(text);
        }
      }
    }

    if (descriptionParts.isEmpty) {
      throw Exception('Invalid description received');
    }

    return descriptionParts.join(' ').trim();
  }

  Future<String> _describeOffline(
    String imagePath,
  ) async {
    if (_isClosed) {
      throw Exception('Scene service is closed');
    }

    final image = InputImage.fromFilePath(imagePath);

    final labels = await _labeler.processImage(image);

    if (_isClosed) {
      throw Exception('Scene service was closed');
    }

    if (labels.isEmpty) {
      return 'I could not identify any clear objects in the image.';
    }

    final sortedLabels = [...labels]
      ..sort(
        (a, b) => b.confidence.compareTo(a.confidence),
      );

    final topLabels = sortedLabels.take(5).toList();

    final objects = topLabels
        .map((label) => label.label)
        .toSet()
        .toList();

    if (objects.isEmpty) {
      return 'I could not identify any clear objects in the image.';
    }

    return 'The image may contain: ${objects.join(', ')}.';
  }

  Future<void> close() async {
    if (_isClosed) return;

    _isClosed = true;

    // Wait for ongoing processing before closing ML Kit.
    if (_isProcessing && _processingCompleter != null) {
      await _processingCompleter!.future;
    }

    await _labeler.close();
  }
}
