import 'package:flutter_test/flutter_test.dart';
import 'package:ungdunghoctienganh/data/placement_data.dart';

/// Tạo danh sách kết quả: [a1] câu đúng đầu tiên trong 6 câu A1,
/// rồi [a2] câu đúng đầu tiên trong 6 câu A2 (null = không làm phần A2).
List<bool> _flags(int a1, int? a2) => [
      for (var i = 0; i < kQuestionsPerLevel; i++) i < a1,
      if (a2 != null)
        for (var i = 0; i < kQuestionsPerLevel; i++) i < a2,
    ];

void main() {
  group('Bộ đề kiểm tra đầu vào', () {
    test('PT1 - Có 12 câu: 6 câu A1 rồi 6 câu A2', () {
      expect(kPlacementQuestions.length, kQuestionsPerLevel * 2);
      for (var i = 0; i < kPlacementQuestions.length; i++) {
        final expected = i < kQuestionsPerLevel ? 'A1' : 'A2';
        expect(kPlacementQuestions[i].level, expected, reason: 'câu ${i + 1}');
      }
    });

    test('PT2 - Mỗi câu có 3 lựa chọn và đáp án nằm trong lựa chọn', () {
      for (final q in kPlacementQuestions) {
        expect(q.options.length, 3);
        expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.options.toSet().length, q.options.length,
            reason: 'lựa chọn không được trùng nhau: ${q.prompt}');
      }
    });

    test('PT3 - Mỗi mức có ít nhất 1 câu nghe và câu nghe có nội dung đọc', () {
      for (final level in ['A1', 'A2']) {
        final listening = kPlacementQuestions.where(
            (q) => q.level == level && q.skill == PlacementSkill.listening);
        expect(listening, isNotEmpty);
        for (final q in listening) {
          expect(q.say, isNotNull);
          expect(q.say!.trim(), isNotEmpty);
        }
      }
    });
  });

  group('Chấm điểm', () {
    test('PT4 - Đúng hết: xếp A2, bắt đầu ở bài 8', () {
      final r = gradePlacement(_flags(6, 6));
      expect(r.level, 'A2');
      expect(r.startLesson, kStartA2);
      expect(r.prefsLevel, 'Elementary');
      expect(r.correct, 12);
      expect(r.total, 12);
    });

    test('PT5 - Sai hết: xếp A1, bắt đầu từ bài đầu', () {
      final r = gradePlacement(_flags(0, null));
      expect(r.level, 'A1');
      expect(r.startLesson, kStartA1);
      expect(r.prefsLevel, 'Beginner');
      expect(r.a2Total, 0);
    });

    test('PT6 - Ngưỡng A2: đúng 5 câu A1 và 4 câu A2 là đủ', () {
      expect(gradePlacement(_flags(5, 4)).level, 'A2');
      expect(gradePlacement(_flags(5, 3)).level, 'A1');
      expect(gradePlacement(_flags(4, 6)).level, 'A1');
    });

    test('PT7 - A1 vững (>= 5 câu A1) nhưng chưa đạt A2: bắt đầu ở bài 4', () {
      final r = gradePlacement(_flags(5, 3));
      expect(r.level, 'A1');
      expect(r.startLesson, kStartA1Solid);
      expect(r.label, 'A1 · Cơ bản vững');
    });

    test('PT8 - A1 yếu hoặc trung bình (< 5 câu A1): bắt đầu từ bài đầu', () {
      expect(gradePlacement(_flags(4, 6)).startLesson, kStartA1);
      expect(gradePlacement(_flags(3, 2)).startLesson, kStartA1);
      expect(gradePlacement(_flags(4, 6)).label, 'A1 · Mới bắt đầu');
    });

    test('PT9 - Số câu từng phần được ghi đúng', () {
      final r = gradePlacement(_flags(5, 2));
      expect(r.a1Correct, 5);
      expect(r.a1Total, 6);
      expect(r.a2Correct, 2);
      expect(r.a2Total, 6);
      expect(r.correct, 7);
      expect(r.total, 12);
    });

    test('PT10 - withStart giữ nguyên điểm và trình độ, chỉ đổi bài bắt đầu', () {
      final r = gradePlacement(_flags(6, 6)).withStart(0);
      expect(r.level, 'A2');
      expect(r.startLesson, 0);
      expect(r.correct, 12);
    });
  });

  group('Dừng sớm', () {
    test('PT11 - Sau 6 câu A1 mà đúng <= 2 thì dừng, đúng >= 3 thì làm tiếp', () {
      expect(placementShouldStop(_flags(2, null)), isTrue);
      expect(placementShouldStop(_flags(0, null)), isTrue);
      expect(placementShouldStop(_flags(3, null)), isFalse);
      expect(placementShouldStop(_flags(6, null)), isFalse);
    });

    test('PT12 - Chưa đủ 6 câu thì chưa dừng; đủ 12 câu thì dừng', () {
      expect(placementShouldStop([]), isFalse);
      expect(placementShouldStop([false, false, false]), isFalse);
      expect(placementShouldStop(_flags(6, 6)), isTrue);
    });

    test('PT13 - Dừng sớm: chỉ có phần A1, xếp A1 từ bài đầu', () {
      final flags = _flags(2, null);
      expect(flags.length, kQuestionsPerLevel);
      final r = gradePlacement(flags);
      expect(r.level, 'A1');
      expect(r.startLesson, kStartA1);
      expect(r.a1Total, 6);
      expect(r.a2Total, 0);
      expect(r.total, 6);
    });
  });
}
