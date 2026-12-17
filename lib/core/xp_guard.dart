import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_state.dart';

/// Chống cày XP: học lại bài cũ không có XP, luyện IPA có trần mỗi ngày.
class XpGuard {
  static const ipaDailyCap = 30;

  static int lessonGain({required int index, required int done, required int gain}) =>
      index < done ? 0 : gain;

  static Future<int> takeIpa(int userId, int want) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'ipa_xp_${userId}_${AppState.dayOf(DateTime.now())}';
    final used = prefs.getInt(key) ?? 0;
    final gain = want.clamp(0, ipaDailyCap - used).toInt();
    await prefs.setInt(key, used + gain);
    return gain;
  }
}
