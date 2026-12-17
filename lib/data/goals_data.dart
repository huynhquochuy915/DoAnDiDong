import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/app_state.dart';

/// Nhiệm vụ hằng ngày
class Quest {
  final String title;
  final int target;
  final int Function(AppState) current;
  const Quest(this.title, this.target, this.current);
}

final quests = [
  Quest('Hoàn thành 1 bài học', 1, (s) => s.lessonsToday),
  Quest('Kiếm 30 XP', 30, (s) => s.xpToday),
  Quest('Ôn tập 3 thẻ từ vựng', 3, (s) => s.reviewsToday),
];

/// Huy hiệu thành tích
class Achievement {
  final String title, desc;
  final IconData icon;
  final Color color;
  final bool Function(AppState) earned;
  final String Function(AppState) progress;
  const Achievement(this.title, this.desc, this.icon, this.color, this.earned, this.progress);
}

final achievements = [
  Achievement('Bước đầu tiên', 'Hoàn thành bài học đầu tiên', Icons.flag, C.success,
      (s) => s.lessonsDone >= 1, (s) => '${s.lessonsDone}/1'),
  Achievement('Chăm chỉ', 'Hoàn thành 5 bài học', Icons.emoji_events, C.grape,
      (s) => s.lessonsDone >= 5, (s) => '${s.lessonsDone}/5'),
  Achievement('Hoàn hảo', 'Hoàn thành 1 bài không sai câu nào', Icons.star, C.warning,
      (s) => s.perfectLessons >= 1, (s) => '${s.perfectLessons}/1'),
  Achievement('Rực cháy', 'Đạt chuỗi học 7 ngày liên tiếp', Icons.local_fire_department, C.coral,
      (s) => s.streak >= 7, (s) => '${s.streak}/7'),
  Achievement('Thợ săn XP', 'Tích lũy 500 XP', Icons.bolt, C.sky,
      (s) => s.xp >= 500, (s) => '${s.xp}/500'),
  Achievement('Sưu tầm từ vựng', 'Lưu 10 từ vào sổ từ vựng', Icons.menu_book, C.bubble,
      (s) => s.cards.length >= 10, (s) => '${s.cards.length}/10'),
];
