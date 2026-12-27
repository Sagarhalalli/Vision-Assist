
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _speechRateKey = 'speech_rate';
  static const String _languageKey = 'language';
  static const String _hapticKey = 'haptic_enabled';
  static const String _volumeKey = 'speech_volume';
  static const String _fontSizeKey = 'font_size';
  static const String _highContrastKey = 'high_contrast';

  static const double defaultSpeechRate = 0.45;
  static const double defaultVolume = 1.0;
  static const double defaultFontSize = 16.0;

  static const String defaultLanguage = 'en-IN';

  static const List<String> supportedLanguages = [
    'en-IN',
    'hi-IN',
    'kn-IN',
  ];

  Future<double> getSpeechRate() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getDouble(_speechRateKey) ??
        defaultSpeechRate;
  }

  Future<void> setSpeechRate(double rate) async {
    if (!rate.isFinite) {
      throw ArgumentError('Invalid speech rate');
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble(
      _speechRateKey,
      rate.clamp(0.1, 1.0).toDouble(),
    );
  }

  Future<String> getLanguage() async {
    final prefs = await SharedPreferences.getInstance();

    final language =
        prefs.getString(_languageKey) ?? defaultLanguage;

    return supportedLanguages.contains(language)
        ? language
        : defaultLanguage;
  }

  Future<void> setLanguage(String language) async {
    if (!supportedLanguages.contains(language)) {
      throw ArgumentError(
        'Unsupported language: $language',
      );
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_languageKey, language);
  }

  Future<bool> getHapticEnabled() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_hapticKey) ?? true;
  }

  Future<void> setHapticEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_hapticKey, enabled);
  }

  Future<double> getSpeechVolume() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getDouble(_volumeKey) ?? defaultVolume;
  }

  Future<void> setSpeechVolume(double volume) async {
    if (!volume.isFinite) {
      throw ArgumentError('Invalid speech volume');
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble(
      _volumeKey,
      volume.clamp(0.0, 1.0).toDouble(),
    );
  }

  Future<double> getFontSize() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getDouble(_fontSizeKey) ??
        defaultFontSize;
  }

  Future<void> setFontSize(double size) async {
    if (!size.isFinite) {
      throw ArgumentError('Invalid font size');
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setDouble(
      _fontSizeKey,
      size.clamp(14.0, 24.0).toDouble(),
    );
  }

  Future<bool> getHighContrast() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_highContrastKey) ?? false;
  }

  Future<void> setHighContrast(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_highContrastKey, enabled);
  }

  // Reset all saved settings.
  Future<void> resetSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await Future.wait([
      prefs.remove(_speechRateKey),
      prefs.remove(_languageKey),
      prefs.remove(_hapticKey),
      prefs.remove(_volumeKey),
      prefs.remove(_fontSizeKey),
      prefs.remove(_highContrastKey),
    ]);
  }

  // Clear settings (same operation as reset).
  Future<void> clearSettings() async {
    await resetSettings();
  }
}
