
enum VoiceCommand {
  startDetection,
  stopDetection,
  readText,
  describeScene,
  stop,
  repeat,
  openSettings,
  unknown,
}

class VoiceCommandParser {
  VoiceCommand parse(String input) {
    final command = input
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r"[^\w\s]"), '')
        .replaceAll(RegExp(r'\s+'), ' ');

    if (command.isEmpty) {
      return VoiceCommand.unknown;
    }

    // OPEN SETTINGS
    if (command.contains('settings') ||
        command.contains('open setting') ||
        command.contains('change settings')) {
      return VoiceCommand.openSettings;
    }

    // STOP LIVE DETECTION
    if (command.contains('stop detection') ||
        command.contains('stop camera') ||
        command.contains('disable detection') ||
        command.contains('pause detection') ||
        command.contains('turn off camera') ||
        command == 'pause' ||
        command == 'stop detecting') {
      return VoiceCommand.stopDetection;
    }

    // START LIVE DETECTION
    if (command.contains('start detection') ||
        command.contains('start camera') ||
        command.contains('begin detection') ||
        command.contains('detect objects') ||
        command.contains('enable detection') ||
        command.contains('start object detection') ||
        command.contains('turn on camera') ||
        command == 'start' ||
        command == 'resume detection') {
      return VoiceCommand.startDetection;
    }

    // STOP SPEECH
    if (command == 'stop' ||
        command.contains('be silent') ||
        command.contains('quiet') ||
        command.contains('stop speaking') ||
        command.contains('stop talking') ||
        command.contains('be quiet') ||
        command.contains('silence')) {
      return VoiceCommand.stop;
    }

    // REPEAT LAST RESULT
    if (command.contains('repeat') ||
        command.contains('say again') ||
        command.contains('repeat that') ||
        command == 'again') {
      return VoiceCommand.repeat;
    }

    // DESCRIBE SURROUNDINGS
    if (command.contains('describe') ||
        command.contains('surroundings') ||
        command.contains('what is around') ||
        command.contains('what is in front') ||
        command.contains('what do you see') ||
        command.contains('what is ahead') ||
        command.contains('what is nearby') ||
        command.contains('describe my surroundings') ||
        command.contains('describe the scene')) {
      return VoiceCommand.describeScene;
    }

    // READ TEXT
    if (command.contains('read') ||
        command.contains('read this') ||
        command.contains('read text') ||
        command.contains('read sign') ||
        command.contains('read document') ||
        command.contains('read the board') ||
        command.contains('read aloud')) {
      return VoiceCommand.readText;
    }

    return VoiceCommand.unknown;
  }
}
