import 'dart:math';

import 'constants.dart';

/// Số liệu học tập của MỘT ngày, đọc từ SQLite (xem DatabaseHelper.dayStats).
class DayStats {
  final int lessons, seconds, xp, right, wrong;

  /// Điểm luyện nói trung bình trong ngày (bỏ qua chế độ demo); null nếu không luyện.
  final int? speaking;

  /// Điểm Final Test trung bình trong ngày; null nếu ngày đó chưa làm bài.
  final int? finalTest;

  const DayStats({
    this.lessons = 0,
    this.seconds = 0,
    this.xp = 0,
    this.right = 0,
    this.wrong = 0,
    this.speaking,
    this.finalTest,
  });

  int get answered => right + wrong;

  /// % câu đúng khi làm bài học; null nếu hôm đó chưa trả lời câu nào.
  int? get accuracy => answered == 0 ? null : (right * 100 / answered).round();

  int get minutes => seconds <= 0 ? 0 : max(1, (seconds / 60).round());

  /// Có hoạt động học tập trong ngày, kể cả khi chưa đủ dữ liệu để chấm chất lượng.
  bool get hasActivity =>
      lessons > 0 || seconds > 0 || xp > 0 || answered > 0 || speaking != null || finalTest != null;

  /// Có ít nhất một chỉ số chất lượng để đánh giá.
  bool get hasData => accuracy != null || speaking != null || finalTest != null;

  /// Điểm chất lượng trong ngày (0..100), lấy trung bình những chỉ số có dữ liệu.
  /// Thời gian và XP chỉ là thông tin tham khảo, không được dùng để kết luận tiến bộ.
  int? get score {
    final parts = <int>[
      if (accuracy != null) accuracy!,
      if (speaking != null) speaking!,
      if (finalTest != null) finalTest!,
    ];
    if (parts.isEmpty) return null;
    return (parts.reduce((x, y) => x + y) / parts.length).round();
  }

  /// Chỉ so sánh các chỉ số chất lượng có dữ liệu ở CẢ HAI ngày.
  /// Ví dụ: accuracy hôm nay không được đem so với speaking hôm qua.
  int? comparableScore(DayStats other) {
    final parts = <int>[
      if (accuracy != null && other.accuracy != null) accuracy!,
      if (speaking != null && other.speaking != null) speaking!,
      if (finalTest != null && other.finalTest != null) finalTest!,
    ];
    if (parts.isEmpty) return null;
    return (parts.reduce((x, y) => x + y) / parts.length).round();
  }
}

enum Trend { up, same, down, noToday, noYesterday, notComparable, unavailable }

/// Kết quả so sánh hôm nay với hôm qua.
class DailyReview {
  final DayStats today, yesterday;
  final Trend trend;

  /// Chênh lệch tính trên những chỉ số chất lượng chung; null nếu không thể so sánh.
  final int? delta;

  const DailyReview(this.today, this.yesterday, this.trend, this.delta);

  factory DailyReview.unavailable() =>
      const DailyReview(DayStats(), DayStats(), Trend.unavailable, null);

  factory DailyReview.compare(DayStats today, DayStats yesterday) {
    if (!today.hasActivity) {
      return DailyReview(today, yesterday, Trend.noToday, null);
    }
    if (!yesterday.hasActivity) {
      return DailyReview(today, yesterday, Trend.noYesterday, null);
    }
    if (today.score == null || yesterday.score == null) {
      return DailyReview(today, yesterday, Trend.notComparable, null);
    }

    final todayComparable = today.comparableScore(yesterday);
    final yesterdayComparable = yesterday.comparableScore(today);
    if (todayComparable == null || yesterdayComparable == null) {
      return DailyReview(today, yesterday, Trend.notComparable, null);
    }

    final d = todayComparable - yesterdayComparable;
    final trend = d >= kTrendTolerance
        ? Trend.up
        : d <= -kTrendTolerance
            ? Trend.down
            : Trend.same;
    return DailyReview(today, yesterday, trend, d);
  }

  String get headline {
    switch (trend) {
      case Trend.up:
        return 'Great progress!';
      case Trend.same:
        return 'Good job! Maintaining your performance';
      case Trend.down:
        return 'Keep practising!';
      case Trend.noToday:
        return "You haven't studied today";
      case Trend.noYesterday:
        return 'Not enough data from yesterday';
      case Trend.notComparable:
        return 'Not enough comparable data';
      case Trend.unavailable:
        return "Couldn't load learning data";
    }
  }

  String get advice {
    final d = delta ?? 0;
    switch (trend) {
      case Trend.up:
        return 'Your learning performance has improved by $d points compared to yesterday.';
      case Trend.same:
        return "You're maintaining a consistent learning performance. Keep it up!";
      case Trend.down:
        return 'Your comparable learning score is ${-d} points lower. Review your weak areas and try again.';
      case Trend.noToday:
        return 'Start learning today to track your progress!';
      case Trend.noYesterday:
        return 'Today is your starting point. From tomorrow, the app can compare your progress.';
      case Trend.notComparable:
        return 'The two days do not have the same quality metric available. Keep practising so the app can make a fair comparison.';
      case Trend.unavailable:
        return 'There was a problem reading your study data. Please open the Stats section again.';
    }
  }
}
