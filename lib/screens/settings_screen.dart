
import 'package:material_ui/material_ui.dart';

import '../services/settings_service.dart';
import '../viewmodels/assistant_view_model.dart';

class SettingsScreen extends StatefulWidget {
  final AssistantViewModel viewModel;

  const SettingsScreen({
    super.key,
    required this.viewModel,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settings = SettingsService();

  static const Color normalBackground = Color(0xFF080F1E);
  static const Color normalSurface = Color(0xFF111D32);
  static const Color blue = Color(0xFF3987FF);
  static const Color cyan = Color(0xFF35D5E8);

  double speechRate = 0.45;
  double speechVolume = 1.0;
  double fontSize = 16.0;

  String language = 'en-IN';

  bool hapticEnabled = true;
  bool highContrast = false;
  bool isLoading = true;

  Color get background =>
      highContrast ? Colors.black : normalBackground;

  Color get surface =>
      highContrast ? const Color(0xFF080808) : normalSurface;

  Color get primaryText => Colors.white;

  Color get secondaryText =>
      highContrast ? Colors.white : Colors.white70;

  Color get borderColor =>
      highContrast ? Colors.white : Colors.white10;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  // LOAD SAVED SETTINGS
  Future<void> loadSettings() async {
    try {
      final values = await Future.wait([
        _settings.getSpeechRate(),
        _settings.getSpeechVolume(),
        _settings.getLanguage(),
        _settings.getHapticEnabled(),
        _settings.getFontSize(),
        _settings.getHighContrast(),
      ]);

      if (!mounted) return;

      setState(() {
        speechRate =
            (values[0] as double).clamp(0.1, 1.0).toDouble();

        speechVolume =
            (values[1] as double).clamp(0.0, 1.0).toDouble();

        final savedLanguage = values[2] as String;

        language = SettingsService.supportedLanguages
                .contains(savedLanguage)
            ? savedLanguage
            : SettingsService.defaultLanguage;

        hapticEnabled = values[3] as bool;

        fontSize =
            (values[4] as double).clamp(14.0, 24.0).toDouble();

        highContrast = values[5] as bool;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Settings loading error: $e');

      if (!mounted) return;

      setState(() => isLoading = false);
      _showError('Could not load settings.');
    }
  }

  // SPEECH SPEED
  Future<void> updateRate(double value) async {
    setState(() => speechRate = value);

    try {
      await widget.viewModel.updateSpeechRate(value);
    } catch (e) {
      debugPrint('Speech rate update error: $e');
      _showError('Could not update speech speed.');
    }
  }

  // SPEECH VOLUME
  Future<void> updateVolume(double value) async {
    setState(() => speechVolume = value);

    try {
      await widget.viewModel.updateVolume(value);
    } catch (e) {
      debugPrint('Volume update error: $e');
      _showError('Could not update speech volume.');
    }
  }

  // LANGUAGE
  Future<void> updateLanguage(String? value) async {
    if (value == null) return;

    setState(() => language = value);

    try {
      await widget.viewModel.updateLanguage(value);
    } catch (e) {
      debugPrint('Language update error: $e');
      _showError('Could not update language.');
    }
  }

  // HAPTIC FEEDBACK
  Future<void> updateHaptic(bool value) async {
    setState(() => hapticEnabled = value);

    try {
      await widget.viewModel.updateHaptic(value);
    } catch (e) {
      debugPrint('Haptic update error: $e');
      _showError('Could not update haptic feedback.');
    }
  }

  // FONT SIZE
  Future<void> updateFontSize(double value) async {
    setState(() => fontSize = value);

    try {
      await _settings.setFontSize(value);
    } catch (e) {
      debugPrint('Font size update error: $e');
      _showError('Could not update text size.');
    }
  }

  // HIGH CONTRAST
  Future<void> updateHighContrast(bool value) async {
    setState(() => highContrast = value);

    try {
      await _settings.setHighContrast(value);
    } catch (e) {
      debugPrint('High contrast update error: $e');
      _showError('Could not update contrast mode.');
    }
  }

  // SECTION HEADER
  Widget sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 27, bottom: 13),
      child: Row(
        children: [
          Icon(
            icon,
            color: highContrast ? Colors.white : cyan,
            size: 22,
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: TextStyle(
              color: primaryText,
              fontSize: fontSize + 1,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // SETTINGS CARD
  Widget settingsCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }

  // SLIDER SETTING
  Widget sliderSetting({
    required String title,
    required String description,
    required IconData icon,
    required double value,
    required String displayValue,
    required double min,
    required double max,
    required int divisions,
    required String semanticsLabel,
    required ValueChanged<double> onChanged,
  }) {
    return settingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: highContrast ? Colors.white : cyan,
                size: 23,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: primaryText,
                        fontSize: fontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        color: secondaryText,
                        fontSize: fontSize - 4,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                displayValue,
                style: TextStyle(
                  color: highContrast ? Colors.white : cyan,
                  fontSize: fontSize - 1,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label: semanticsLabel,
            value: displayValue,
            child: Slider(
              value: value.clamp(min, max).toDouble(),
              min: min,
              max: max,
              divisions: divisions,
              activeColor: blue,
              inactiveColor:
                  highContrast ? Colors.white54 : Colors.white24,
              onChanged: isLoading ? null : onChanged,
            ),
          ),
        ],
      ),
    );
  }

  // SWITCH SETTING
  Widget switchSetting({
    required String title,
    required String description,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return settingsCard(
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(
          icon,
          color: highContrast ? Colors.white : cyan,
          size: 27,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: primaryText,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          description,
          style: TextStyle(
            color: secondaryText,
            fontSize: fontSize - 4,
          ),
        ),
        value: value,
        activeThumbColor: Colors.white,
        activeTrackColor: blue,
        onChanged: isLoading ? null : onChanged,
      ),
    );
  }

  // BUILD SCREEN
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Accessibility Settings',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: fontSize + 3,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: cyan),
            )
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                children: [
                  // HEADER
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: highContrast
                            ? [
                                Colors.black,
                                const Color(0xFF292929),
                              ]
                            : const [
                                Color(0xFF174C91),
                                Color(0xFF25205E),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: highContrast
                          ? Border.all(color: Colors.white)
                          : null,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.accessibility_new_rounded,
                          color: Colors.white,
                          size: 43,
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Make it yours',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: fontSize + 5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Customize your assistant experience.',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: fontSize - 3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // SPEECH PREFERENCES
                  sectionHeader(
                    'Speech Preferences',
                    Icons.record_voice_over_rounded,
                  ),

                  sliderSetting(
                    title: 'Speech Speed',
                    description: 'Adjust how fast the assistant speaks',
                    icon: Icons.speed_rounded,
                    value: speechRate,
                    displayValue: speechRate.toStringAsFixed(2),
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    semanticsLabel: 'Speech speed',
                    onChanged: updateRate,
                  ),

                  const SizedBox(height: 13),

                  sliderSetting(
                    title: 'Speech Volume',
                    description: 'Adjust assistant voice volume',
                    icon: Icons.volume_up_rounded,
                    value: speechVolume,
                    displayValue: '${(speechVolume * 100).round()}%',
                    min: 0.0,
                    max: 1.0,
                    divisions: 10,
                    semanticsLabel: 'Speech volume',
                    onChanged: updateVolume,
                  ),

                  // LANGUAGE
                  sectionHeader(
                    'Language',
                    Icons.language_rounded,
                  ),

                  settingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.translate_rounded,
                              color: highContrast ? Colors.white : cyan,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Assistant Language',
                              style: TextStyle(
                                color: primaryText,
                                fontSize: fontSize,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        DropdownButtonFormField<String>(
                          initialValue: language,
                          dropdownColor: surface,
                          style: TextStyle(
                            color: primaryText,
                            fontSize: fontSize - 1,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: background,
                            contentPadding:
                                const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: BorderSide(
                                color: borderColor,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(13),
                              borderSide: BorderSide(
                                color: borderColor,
                              ),
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'en-IN',
                              child: Text('English'),
                            ),
                            DropdownMenuItem(
                              value: 'hi-IN',
                              child: Text('हिन्दी (Hindi)'),
                            ),
                            DropdownMenuItem(
                              value: 'kn-IN',
                              child: Text('ಕನ್ನಡ (Kannada)'),
                            ),
                          ],
                          onChanged: isLoading ? null : updateLanguage,
                        ),
                      ],
                    ),
                  ),

                  // ACCESSIBILITY
                  sectionHeader(
                    'Accessibility',
                    Icons.accessibility_new_rounded,
                  ),

                  switchSetting(
                    title: 'Haptic Feedback',
                    description: 'Enable vibration for obstacle warnings',
                    icon: Icons.vibration_rounded,
                    value: hapticEnabled,
                    onChanged: updateHaptic,
                  ),

                  const SizedBox(height: 13),

                  switchSetting(
                    title: 'High Contrast Mode',
                    description: 'Use stronger contrast for visibility',
                    icon: Icons.contrast_rounded,
                    value: highContrast,
                    onChanged: updateHighContrast,
                  ),

                  const SizedBox(height: 13),

                  sliderSetting(
                    title: 'Text Size',
                    description: 'Adjust text size throughout the app',
                    icon: Icons.format_size_rounded,
                    value: fontSize,
                    displayValue: '${fontSize.round()} px',
                    min: 14,
                    max: 24,
                    divisions: 10,
                    semanticsLabel: 'Text size',
                    onChanged: updateFontSize,
                  ),

                  const SizedBox(height: 28),

                  // SAVE AND RETURN
                  SizedBox(
                    height: 58,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text(
                        'Save & Return',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Center(
                    child: Text(
                      'VISION ASSIST 2.0',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
