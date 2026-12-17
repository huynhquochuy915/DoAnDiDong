import 'package:flutter_test/flutter_test.dart';
import 'package:ungdunghoctienganh/core/grading.dart';
import 'package:ungdunghoctienganh/core/grading_display.dart';
import 'package:ungdunghoctienganh/data/lesson_data.dart';
import 'package:ungdunghoctienganh/data/pronounce_data.dart';
import 'package:ungdunghoctienganh/models/question.dart';

void main() {
  group('Mở rộng kho bài học (16 bài × 8 câu)', () {
    test('Có đủ 16 bài học, giữ nguyên 8 bài gốc và thêm 8 bài mới hợp lệ', () {
      expect(lessons.length, 45);
      expect(
        lessons.take(8).map((l) => l.title).toList(),
        [
          'Hello!',
          'I am…',
          'Numbers',
          'Colors',
          'Family',
          'Food',
          'Café',
          'Checkpoint',
        ],
      );
      expect(
        lessons.skip(8).take(8).map((l) => l.title).toList(),
        [
          'Daily Routine',
          'Time & Days',
          'Weather & Seasons',
          'Shopping & Prices',
          'Directions & Places',
          'At the Airport & Hotel',
          'Jobs & Office',
          'Health & Emotions',
        ],
      );
    });

    test('Mỗi bài học có đúng 8 câu, bài mới đủ 5 dạng bài, không trùng câu và đáp án duy nhất', () {
      final seenNewKeys = <String>{};

      for (var li = 0; li < lessons.length; li++) {
        final lesson = lessons[li];
        expect(lesson.questions.length, 8, reason: 'Bài ${li + 1} (${lesson.title}) phải có 8 câu');

        final typesInLesson = <QType>{};
        for (final q in lesson.questions) {
          typesInLesson.add(q.type);
          switch (q.type) {
            case QType.choice:
            case QType.fill:
              expect(q.options.length, greaterThanOrEqualTo(3));
              expect(q.options.where((o) => o == q.answer).length, 1,
                  reason: 'Đáp án đúng phải xuất hiện duy nhất 1 lần: ${q.prompt}');
              break;
            case QType.match:
              expect(q.pairs.length, 4);
              break;
            case QType.listenType:
              expect((q.say ?? '').trim(), isNotEmpty);
              expect(q.answer.trim(), isNotEmpty);
              break;
            case QType.order:
              expect(q.words.length, greaterThanOrEqualTo(3));
              break;
          }

          if (li >= 8) {
            final sig =
                '${q.type.name}|${q.prompt}|${q.sentence}|${q.answer}|${q.words.join(' ')}|${q.pairs.map((p) => p[0]).join(',')}';
            expect(seenNewKeys.add(sig), isTrue,
                reason: 'Phát hiện câu hỏi trùng lặp trong Bài ${li + 1}: $sig');
          }
        }

        // Bài 9-16 phải phủ đủ cả 5 dạng bài
        if (li >= 8) {
          expect(typesInLesson, containsAll(QType.values),
              reason: 'Bài ${li + 1} (${lesson.title}) phải có đủ 5 dạng bài');
        }
      }
    });
  });

  group('Ngân hàng 18 câu luyện phát âm (A1/A2/B1)', () {
    test('Có đúng 18 câu, chia đều 6 câu mỗi cấp và giữ nguyên câu gốc ở đầu A1', () {
      expect(kPronounceSentences.length, 18);
      for (final lv in kPronounceLevels) {
        final list = pronounceSentencesByLevel(lv);
        expect(list.length, 6, reason: 'Cấp $lv phải có đúng 6 câu');
      }
      final firstA1 = pronounceSentencesByLevel('A1').first;
      expect(firstA1.text, 'I want to learn English');
      expect(firstA1.fullIpa, '/aɪ wɒnt tuː lɜːn ˈɪŋɡlɪʃ/');

      for (final s in kPronounceSentences) {
        expect(s.words.length, s.ipa.length,
            reason: 'Số từ và số phiên âm IPA phải khớp nhau: ${s.text}');
        expect(s.fullIpa.trim(), isNotEmpty);
        expect(s.viMeaning.trim(), isNotEmpty);
      }
    });
  });

  group('Ánh xạ hiển thị Thang đánh giá tiếng Việt (khớp grading.dart)', () {
    test('gradeDisplayOf khớp đúng ngưỡng với gradeOf ở mọi mốc biên', () {
      const boundaries = [100, 90, 89, 75, 74, 60, 59, 40, 39, 0];
      for (final p in boundaries) {
        final g = gradeOf(p);
        final d = gradeDisplayOf(p);
        expect(d.minPercent, g.minPercent, reason: 'Mốc $p% không khớp ngưỡng');
        expect(d.meaning, g.meaning, reason: 'Mốc $p% không khớp ý nghĩa');
        expect(d.messageVi.trim(), isNotEmpty);
        expect(d.nextStepVi.trim(), isNotEmpty);
        expect(d.cefr.trim(), isNotEmpty);
      }

      expect(gradeDisplayOf(95).cefr, 'B1');
      expect(gradeDisplayOf(80).cefr, 'A2+');
      expect(gradeDisplayOf(65).cefr, 'A2 · Đạt');
      expect(gradeDisplayOf(45).cefr, 'A1');
      expect(gradeDisplayOf(20).cefr, 'Cần ôn tập');
    });
  });
}
