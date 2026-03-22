import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final FlutterTts _tts = FlutterTts();
  static bool _initialized = false;
  static bool _speaking = false;
  static String _currentLang = 'en-US';

  static Future<void> init() async {
    if (_initialized) return;
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.48);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _tts.setCompletionHandler(() => _speaking = false);
    _initialized = true;
  }

  static Future<void> setLanguage(String langCode) async {
    await init();
    if (_currentLang != langCode) {
      _currentLang = langCode;
      await _tts.setLanguage(langCode);
      // Adjust speech rate for Tamil (slightly slower for clarity)
      await _tts.setSpeechRate(langCode == 'ta-IN' ? 0.42 : 0.48);
    }
  }

  static Future<void> speak(String text) async {
    await init();
    if (_speaking) await _tts.stop();
    _speaking = true;
    final clean = text
      .replaceAll('*', '').replaceAll('#', '')
      .replaceAll('_', '').replaceAll('`', '');
    await _tts.speak(clean);
  }

  static Future<void> speakAlert(String status, String reason) async {
    await init();
    await _tts.stop();
    await _tts.speak(
      'Health $status! $reason. '
      'Emergency contact has been notified.');
  }

  static Future<void> stop() async {
    await _tts.stop();
    _speaking = false;
  }

  static bool get isSpeaking => _speaking;
}