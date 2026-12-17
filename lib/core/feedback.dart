import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'logger.dart';

/// Phản hồi đúng/sai khi làm bài: rung + âm thanh.
/// Mọi lỗi (máy không rung được, thiếu file âm thanh...) đều bị bỏ qua, app vẫn chạy.
class Fx {
  Fx._();

  static AudioPlayer? _player;

  static Future<void> right() async {
    try {
      await HapticFeedback.lightImpact();
    } catch (e, st) {
      logError('feedback.right', e, st);
    }
    await _play('sounds/correct.mp3');
  }

  static Future<void> wrong() async {
    try {
      await HapticFeedback.vibrate();
    } catch (e, st) {
      logError('feedback.wrong', e, st);
    }
    await _play('sounds/wrong.mp3');
  }

  static Future<void> _play(String asset) async {
    try {
      final p = _player ??= AudioPlayer();
      await p.stop();
      await p.play(AssetSource(asset));
    } catch (e, st) {
      logError('feedback._play', e, st);
    }
  }
}
