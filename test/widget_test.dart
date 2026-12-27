
import 'package:flutter_test/flutter_test.dart';
import 'package:vision_assist/services/voice_command_parser.dart';

void main() {
  group('Vision Assist Voice Command Tests', () {
    final parser = VoiceCommandParser();

    test('Recognizes read text command', () {
      expect(
        parser.parse('Read this text'),
        VoiceCommand.readText,
      );
    });

    test('Recognizes describe scene command', () {
      expect(
        parser.parse('Describe my surroundings'),
        VoiceCommand.describeScene,
      );
    });

    test('Recognizes stop command', () {
      expect(
        parser.parse('Stop speaking'),
        VoiceCommand.stop,
      );
    });

    test('Recognizes repeat command', () {
      expect(
        parser.parse('Repeat again'),
        VoiceCommand.repeat,
      );
    });

    test('Recognizes settings command', () {
      expect(
        parser.parse('Open settings'),
        VoiceCommand.openSettings,
      );
    });

    test('Recognizes unknown command', () {
      expect(
        parser.parse('Hello there'),
        VoiceCommand.unknown,
      );
    });
  });
}
