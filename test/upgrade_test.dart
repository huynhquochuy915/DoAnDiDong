import 'package:flutter_test/flutter_test.dart';

import 'package:ungdunghoctienganh/core/constants.dart';
import 'package:ungdunghoctienganh/core/daily_review.dart';
import 'package:ungdunghoctienganh/core/grading.dart';
import 'package:ungdunghoctienganh/data/final_test_data.dart';
import 'package:ungdunghoctienganh/models/question.dart';

void main() {
  group('TC4 - Thang đánh giá', () {
    test('gradeOf trả đúng nhãn và ý nghĩa ở các mốc biên', () {
      expect(gradeOf(100).label, 'Brilliant!');
      expect(gradeOf(100).meaning, 'Xuất sắc');
      expect(gradeOf(90).label, 'Brilliant!');
      expect(gradeOf(89).label, 'Great job!');
      expect(gradeOf(75).label, 'Great job!');
      expect(gradeOf(74).label, 'Good progress');
      expect(gradeOf(60).label, 'Good progress');
      expect(gradeOf(59).label, 'Keep practising!');
      expect(gradeOf(40).label, 'Keep practising!');
      expect(gradeOf(39).label, 'Review and try again');
      expect(gradeOf(0).label, 'Review and try again');
      for (final grade in grades) {
        expect(grade.meaning, isNotEmpty);
        expect(grade.message, isNotEmpty);
        expect(grade.nextStep, isNotEmpty);
      }
    });

    test('percentOf không chia cho 0 và làm tròn đúng', () {
      expect(percentOf(17, 20), 85);
      expect(percentOf(12, 20), 60);
      expect(percentOf(0, 0), 0);
    });
  });

  group('TC5 - So sánh hôm nay với hôm qua', () {
    const empty = DayStats();

    test('Nhận diện tiến bộ, giữ phong độ và giảm điểm', () {
      expect(
        DailyReview.compare(
          const DayStats(lessons: 1, right: 8, wrong: 0),
          const DayStats(lessons: 1, right: 6, wrong: 2),
        ).trend,
        Trend.up,
      );

      expect(
        DailyReview.compare(
          const DayStats(lessons: 1, right: 8),
          const DayStats(lessons: 1, right: 8),
        ).trend,
        Trend.same,
      );

      final down = DailyReview.compare(
        const DayStats(lessons: 1, right: 6, wrong: 2),
        const DayStats(lessons: 1, right: 8),
      );
      expect(down.trend, Trend.down);
      expect(down.delta, -25);
    });

    test('Xử lý hôm nay hoặc hôm qua không có hoạt động', () {
      expect(
        DailyReview.compare(empty, const DayStats(lessons: 1, right: 8)).trend,
        Trend.noToday,
      );
      expect(
        DailyReview.compare(const DayStats(lessons: 1, right: 8), empty).trend,
        Trend.noYesterday,
      );
    });

    test('Ngưỡng dung sai và điểm trung bình trong ngày', () {
      expect(kTrendTolerance, 3);
      expect(
        DailyReview.compare(
          const DayStats(speaking: 78),
          const DayStats(speaking: 75),
        ).trend,
        Trend.up,
      );
      expect(
        DailyReview.compare(
          const DayStats(speaking: 76),
          const DayStats(speaking: 75),
        ).trend,
        Trend.same,
      );
      expect(
        const DayStats(lessons: 1, right: 4, wrong: 4, speaking: 90).score,
        70,
      );
    });

    test('Chỉ dùng chỉ số chất lượng có ở cả hai ngày để so sánh', () {
      final commonMetric = DailyReview.compare(
        const DayStats(lessons: 1, right: 9, wrong: 1),
        const DayStats(lessons: 1, right: 7, wrong: 3, speaking: 95),
      );
      expect(commonMetric.trend, Trend.up);
      expect(commonMetric.delta, 20);

      final incomparable = DailyReview.compare(
        const DayStats(speaking: 85),
        const DayStats(lessons: 1, right: 8, wrong: 2),
      );
      expect(incomparable.trend, Trend.notComparable);
      expect(incomparable.delta, isNull);
    });

    test('Final Test được tính là chỉ số chất lượng và so sánh theo ngày', () {
      final review = DailyReview.compare(
        const DayStats(finalTest: 88),
        const DayStats(finalTest: 76),
      );
      expect(review.today.score, 88);
      expect(review.trend, Trend.up);
      expect(review.delta, 12);
    });

    test('Có hoạt động nhưng thiếu chỉ số chất lượng thì không kết luận sai', () {
      final review = DailyReview.compare(
        const DayStats(lessons: 1, seconds: 300, xp: 15),
        const DayStats(lessons: 1, right: 8, wrong: 2),
      );
      expect(review.trend, Trend.notComparable);
      expect(review.delta, isNull);
    });

    test('Lỗi truy vấn được phân biệt với trường hợp không có dữ liệu', () {
      expect(DailyReview.unavailable().trend, Trend.unavailable);
      expect(DailyReview.unavailable().headline, contains("Couldn't load"));
    });
  });

  group('TC6 - Ngân hàng câu hỏi Final Test', () {
    test('Có đủ 20 câu và đủ 5 dạng bài hợp lệ', () {
      expect(finalTest.length, 20);
      final types = finalTest.map((q) => q.type).toSet();
      expect(types, QType.values.toSet());

      for (final q in finalTest) {
        switch (q.type) {
          case QType.choice:
            expect(q.options, contains(q.answer), reason: q.prompt);
            break;
          case QType.fill:
            expect(q.options, contains(q.answer), reason: q.prompt);
            expect(q.sentence, contains('___'), reason: q.prompt);
            break;
          case QType.listenType:
            expect(q.answer.trim(), isNotEmpty, reason: q.prompt);
            break;
          case QType.order:
            expect(q.words.length, greaterThan(1), reason: q.sentence);
            break;
          case QType.match:
            expect(q.pairs.length, 4, reason: q.prompt);
            break;
        }
      }
    });
  });

  group('TC7 - Điều kiện đạt Final Test', () {
    test('Ngưỡng đạt vẫn là 60%', () {
      expect(kTestPassPercent, 60);
      expect(percentOf(12, 20) >= kTestPassPercent, isTrue);
      expect(percentOf(11, 20) >= kTestPassPercent, isFalse);
    });
  });
}
