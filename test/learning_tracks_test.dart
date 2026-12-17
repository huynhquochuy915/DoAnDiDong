import 'package:flutter_test/flutter_test.dart';
import 'package:ungdunghoctienganh/data/final_test_data.dart';
import 'package:ungdunghoctienganh/data/learning_tracks.dart';
import 'package:ungdunghoctienganh/data/lesson_data.dart';
import 'package:ungdunghoctienganh/data/merge.dart';
import 'package:ungdunghoctienganh/models/app_state.dart';
import 'package:ungdunghoctienganh/models/prefs.dart';
import 'package:ungdunghoctienganh/models/question.dart';
import 'package:ungdunghoctienganh/screens/learn/jump_ahead_widgets.dart';

AppState _user(String goal, int done) => AppState.newUser(userId: 1, name: 'A')
  ..prefs = Prefs('Beginner', goal, 10)
  ..done = done;

void main() {
  group('Lộ trình theo mục tiêu', () {
    test('Kho có 45 bài; mỗi lộ trình đúng 25 bài = 5 phần × 5 bài, không lặp bài', () {
      expect(lessons.length, 45);
      for (final t in learningTracks) {
        expect(t.path.length, 25, reason: t.goal);
        expect(t.path.toSet().length, 25, reason: '${t.goal} có bài lặp');
        expect(t.path.every((i) => i >= 0 && i < lessons.length), isTrue);
        expect(t.sectionNames.length, 5, reason: t.goal);
      }
    });

    test('10 bài đầu và 5 bài cuối dùng chung, 10 bài giữa riêng từng mục tiêu', () {
      final core = List.generate(10, (i) => i);
      for (final t in learningTracks) {
        expect(t.path.take(10).toList(), core, reason: t.goal);
        expect(t.path.skip(20).toList(), learningTracks.first.path.skip(20).toList());
      }
      final mids = [for (final t in learningTracks) t.path.skip(10).take(10).toSet()];
      expect(mids[0].intersection(mids[1]), isEmpty);
      expect(mids[0].intersection(mids[2]), isEmpty);
    });

    test('Cả 45 bài của kho đều xuất hiện trong ít nhất một lộ trình', () {
      final all = {for (final t in learningTracks) ...t.path};
      expect(all.length, 45);
    });

    test('Mỗi mục tiêu có 5 bài mới riêng đúng chủ đề', () {
      List<String> titles(String g) => [for (final i in trackPath(g)) lessons[i].title];
      expect(titles('Travel'), containsAll(['Booking a Room', 'Money & Exchange', 'At the Restaurant', 'Sightseeing & Tickets', 'Emergency & Help']));
      expect(titles('Career'), containsAll(['Writing Emails', 'Meetings', 'Job Interview', 'Presentations', 'Negotiation']));
      expect(titles('School'), containsAll(['Classroom Talk', 'Homework & Exams', 'Study Skills', 'Writing an Essay', 'Group Projects']));
    });

    test('Mục tiêu lạ dùng lộ trình Du lịch', () {
      expect(trackFor('Unknown').goal, 'Travel');
    });

    test('masterIndex trả về chỉ số bài trong kho', () {
      expect(masterIndex('Career', 0), 0);
      expect(lessons[masterIndex('Career', 10)].title, 'Jobs & Office');
      expect(lessons[masterIndex('School', 11)].title, 'Classroom Talk');
    });
  });

  group('Đổi mục tiêu và tiến độ theo mục tiêu', () {
    test('creditedDone giữ phần dùng chung, không tính nhầm bài riêng', () {
      expect(creditedDone('Travel', 0, 'Career'), 0);
      expect(creditedDone('Travel', 7, 'School'), 7);
      expect(creditedDone('Travel', 10, 'Career'), 10);
      expect(creditedDone('Travel', 13, 'Career'), 10);
      expect(creditedDone('Travel', 15, 'Travel'), 15);
    });

    test('switchGoal lưu tiến độ cũ và nạp lại khi quay về, không mất bài', () {
      final s = _user('Travel', 15);
      switchGoal(s, 'Career');
      expect(s.prefs.goal, 'Career');
      expect(s.done, 10); // chỉ phần dùng chung
      expect(s.doneByGoal['Travel'], 15);
      s.done = 14; // học thêm ở Công việc
      switchGoal(s, 'Travel');
      expect(s.prefs.goal, 'Travel');
      expect(s.done, 15); // lấy lại tiến độ Du lịch đã lưu
      expect(s.doneByGoal['Career'], 14);
      expect(s.doneByGoal.containsKey('Travel'), isFalse);
    });

    test('switchGoal sang cùng mục tiêu không đổi gì', () {
      final s = _user('School', 12);
      switchGoal(s, 'School');
      expect(s.done, 12);
      expect(s.doneByGoal, isEmpty);
    });

    test('progressFor đọc đúng cho mục tiêu hiện tại và mục tiêu khác', () {
      final s = _user('Travel', 8)..doneByGoal['Career'] = 11;
      expect(s.progressFor('Travel'), 8);
      expect(s.progressFor('Career'), 11);
      expect(s.progressFor('School'), 0);
    });

    test('AppState toJson/fromJson giữ nguyên tiến độ từng mục tiêu', () {
      final s = _user('Travel', 8)..doneByGoal['Career'] = 11;
      final back = AppState.fromJson(s.toJson());
      expect(back.doneByGoal, {'Career': 11});
      expect(back.done, 8);
    });
  });

  group('Quy đổi tiến độ của người dùng cũ', () {
    test('Người học Du lịch đến bài 14 giữ nguyên tiến độ', () {
      for (final d in [0, 5, 10, 13, 14]) {
        expect(migrateLegacyDone('Travel', d), d, reason: 'done=$d');
      }
    });

    test('Người học Công việc/Học tập chỉ giữ các bài liên tiếp từ đầu lộ trình', () {
      expect(migrateLegacyDone('Career', 10), 10);
      expect(migrateLegacyDone('Career', 12), 10); // bài 11 cũ không thuộc Công việc
      expect(migrateLegacyDone('Career', 15), 11); // gồm Jobs & Office (bài 14 cũ)
      expect(migrateLegacyDone('School', 18), 11); // gồm At School (bài 17 cũ)
    });

    test('readCloudProgress: bản cũ không có doneByGoal thì quy đổi, bản mới đọc trực tiếp', () {
      final legacy = readCloudProgress({'done': 15}, 'Career', 0);
      expect(legacy.done, 11);
      final modern = readCloudProgress({
        'done': 12,
        'doneByGoal': {'Career': 12, 'Travel': 20},
      }, 'Travel', 0);
      expect(modern.done, 20);
      expect(modern.byGoal['Career'], 12);
      expect(readCloudProgress({}, 'Travel', 7).done, 7);
    });
  });

  group('Gộp tiến độ với đám mây', () {
    test('Không để số bài mục tiêu này đè sang mục tiêu khác', () {
      final local = _user('Career', 10);
      final cloud = _user('Travel', 20)..doneByGoal['Career'] = 4;
      mergeProgress(local, cloud);
      expect(local.done, 10); // Công việc: max(10, 4)
      expect(local.doneByGoal['Travel'], 20); // Du lịch lấy từ đám mây
    });

    test('Lấy số lớn hơn cho cùng mục tiêu', () {
      final local = _user('Travel', 6);
      final cloud = _user('Travel', 9);
      mergeProgress(local, cloud);
      expect(local.done, 9);
    });
  });

  group('Học vượt bám theo bài bị bỏ qua', () {
    final track = trackLessons('Travel');

    test('Đề lấy từ các bài bị bỏ qua, đủ 8 câu, đáp án nằm trong lựa chọn', () {
      final qs = buildJumpChallenge(track, 0, 10, seed: 1);
      expect(qs.length, kJumpQuestionCount);
      final skipped = {
        for (var k = 0; k < 10; k++) for (final q in track[k].questions) q.prompt,
      };
      for (final q in qs) {
        final options = q['options'] as List<String>;
        expect(options, contains(q['answer']));
        final prompt = q['prompt'] as String;
        expect(
          skipped.contains(prompt) || prompt.startsWith('Complete the sentence'),
          isTrue,
          reason: prompt,
        );
      }
    });

    test('Ngưỡng đạt 3/4 và thưởng XP tăng theo số bài bỏ qua', () {
      expect(jumpPassMark(8), 6);
      expect(jumpPassMark(5), 4);
      expect(jumpRewardXp(1), 24);
      expect(jumpRewardXp(5), 40);
      expect(jumpRewardXp(15), 80);
      expect(jumpRewardXp(100), 100);
      expect(jumpRewardXp(10) > jumpRewardXp(5), isTrue);
    });

    test('Khoảng bài rỗng thì dùng đề dự phòng', () {
      expect(buildJumpChallenge(track, 3, 3, seed: 1), isNotEmpty);
    });
  });

  group('Bài kiểm tra cuối khóa theo mục tiêu', () {
    test('Mỗi mục tiêu có 20 câu nền tảng + 10 câu riêng, không trùng nhau', () {
      for (final g in ['Travel', 'Career', 'School']) {
        final qs = finalTestFor(g);
        expect(qs.length, 30, reason: g);
        final sigs = {for (final q in qs) '${q.type}|${q.prompt}|${q.sentence}|${q.answer}|${q.pairs}'};
        expect(sigs.length, 30, reason: '$g có câu trùng');
      }
      expect(finalTestFor('Career').skip(20).map((q) => q.prompt).toList(),
          isNot(equals(finalTestFor('School').skip(20).map((q) => q.prompt).toList())));
    });

    test('Câu riêng không trùng câu trong bài học và đủ đáp án hợp lệ', () {
      final inLessons = {
        for (final l in lessons)
          for (final q in l.questions) '${q.type}|${q.prompt}|${q.sentence}|${q.answer}|${q.pairs}',
      };
      for (final g in ['Travel', 'Career', 'School']) {
        for (final q in finalTestFor(g).skip(20)) {
          expect(inLessons.contains('${q.type}|${q.prompt}|${q.sentence}|${q.answer}|${q.pairs}'), isFalse,
              reason: q.prompt);
          if (q.type == QType.choice || q.type == QType.fill) {
            expect(q.options, contains(q.answer), reason: q.prompt);
          }
          if (q.type == QType.order) {
            expect(q.words.toSet().length, q.words.length, reason: 'từ lặp: ${q.sentence}');
          }
        }
      }
    });
  });
}
