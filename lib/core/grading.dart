import 'package:flutter/material.dart';
import 'theme.dart';

/// Một bậc trong thang đánh giá dùng chung cho Final Test và đánh giá hằng ngày.
/// label dùng trên giao diện tiếng Anh; meaning giúp người học hiểu nhanh bằng tiếng Việt.
class Grade {
  final int minPercent;
  final String label;
  final String meaning;
  final String message;
  final String nextStep;
  final IconData icon;
  final Color color;

  const Grade(
    this.minPercent,
    this.label,
    this.meaning,
    this.message,
    this.icon,
    this.color, {
    this.nextStep = '',
  });
}

/// Xếp từ cao xuống thấp: gradeOf lấy mức đầu tiên mà điểm đạt được.
const grades = <Grade>[
  Grade(
    90,
    'Brilliant!',
    'Xuất sắc',
    'Outstanding! You have mastered the material — keep up the great work.',
    Icons.emoji_events,
    C.success,
    nextStep: 'Keep this momentum going and try practising with the AI Speak feature.',
  ),
  Grade(
    75,
    'Great job!',
    'Rất tốt',
    'Very good result! A little more practice and you will be even better.',
    Icons.thumb_up,
    C.sky,
    nextStep: 'Review the questions you missed and try the final test again.',
  ),
  Grade(
    60,
    'Good progress',
    'Có tiến bộ',
    'You are on the right track. Keep practising to reach a higher score.',
    Icons.trending_up,
    C.warning,
    nextStep: 'Focus on your weak skills and redo the lessons in those areas.',
  ),
  Grade(
    40,
    'Keep practising!',
    'Cần cố gắng',
    'There are still some areas to improve. Review the lessons and try again.',
    Icons.fitness_center,
    C.bubble,
    nextStep: 'Go back and redo the lessons before retaking the test.',
  ),
  Grade(
    0,
    'Review and try again',
    'Cần ôn tập',
    'Please review all the lessons and vocabulary before retaking the test.',
    Icons.menu_book,
    C.error,
    nextStep: 'Start from lesson 1 and study the vocabulary notebook carefully.',
  ),
];

/// Điểm phần trăm (0..100) -> bậc đánh giá.
Grade gradeOf(int percent) =>
    grades.firstWhere((g) => percent >= g.minPercent, orElse: () => grades.last);

/// Số câu đúng / tổng số câu -> phần trăm làm tròn (tổng = 0 thì trả về 0).
int percentOf(int right, int total) =>
    total <= 0 ? 0 : (right * 100 / total).round();
