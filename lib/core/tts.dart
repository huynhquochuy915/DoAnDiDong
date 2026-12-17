import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Đọc to bằng flutter_tts. Lỗi được in ra console thay vì bị nuốt.
final FlutterTts _tts = FlutterTts();
bool _ready = false;

Future<void> speak(String text) async {
  try {
    if (!_ready) {
      debugPrint('TTS en-US available: ${await _tts.isLanguageAvailable('en-US')}');
      debugPrint('TTS engines: ${await _tts.getEngines}');
      await _tts.setVolume(1.0);
      _ready = true;
    }
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.stop();
    final r = await _tts.speak(text);
    debugPrint('TTS speak result: $r');
  } catch (e) {
    debugPrint('TTS error: $e');
  }
}