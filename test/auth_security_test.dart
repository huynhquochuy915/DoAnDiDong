import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ungdunghoctienganh/core/password_hasher.dart';
import 'package:ungdunghoctienganh/data/merge.dart';
import 'package:ungdunghoctienganh/database/database_helper.dart';
import 'package:ungdunghoctienganh/models/app_state.dart';
import 'package:ungdunghoctienganh/models/prefs.dart';
import 'package:ungdunghoctienganh/models/vocab_card.dart';

AppState _state({int xp = 0, int done = 0, String lastStudy = '', int streak = 0}) =>
    AppState(
      name: 'T',
      prefs: const Prefs('Beginner', 'Travel', 10),
      xp: xp,
      hearts: 5,
      streak: streak,
      done: done,
      lastStudy: lastStudy,
      loggedIn: true,
      cards: [],
    );

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    PasswordHasher.iterations = 1000; // test chạy nhanh
  });

  group('Đăng ký / đăng nhập SQLite', () {
    setUp(() async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(() => db.close());
      await db.execute('PRAGMA foreign_keys = ON');
      await DatabaseHelper.instance.createSchemaOnlyForTest(db);
      await DatabaseHelper.instance.seedMissingLessonsOnDb(db);
      DatabaseHelper.instance.useDatabaseForTest(db);
    });

    test('Email viết hoa / có khoảng trắng vẫn đăng nhập được', () async {
      await DatabaseHelper.instance.register('A', '  User@Mail.COM ', '123456');
      final s = await DatabaseHelper.instance.login('user@mail.com', '123456');
      expect(s.name, 'A');
    });

    test('Sai mật khẩu bị từ chối', () async {
      await DatabaseHelper.instance.register('B', 'b@mail.com', '123456');
      expect(
        () => DatabaseHelper.instance.login('b@mail.com', 'sai-mat-khau'),
        throwsA(isA<AuthException>()),
      );
    });

    test('Đăng ký trùng email (khác hoa/thường) bị từ chối', () async {
      await DatabaseHelper.instance.register('C', 'c@mail.com', '123456');
      expect(
        () => DatabaseHelper.instance.register('C2', 'C@MAIL.com', '123456'),
        throwsA(isA<AuthException>()),
      );
    });
  });

  group('Hợp nhất dữ liệu đồng bộ', () {
    test('mergeCards: thẻ chỉ có một phía được giữ, bản sửa muộn hơn thắng', () {
      final local = [VocabCard(1, 'a', 'x', '', '', box: 3, updatedAtMs: 100)];
      final cloud = [
        VocabCard(1, 'a', 'x', '', '', box: 1, updatedAtMs: 200), // mới hơn
        VocabCard(2, 'b', 'y', '', ''),
      ];
      final merged = mergeCards(local, cloud);
      expect(merged.length, 2);
      expect(merged.first.box, 1); // thắng nhờ updatedAtMs lớn hơn, dù box thấp hơn
    });

    test('mergeCards: cùng thời điểm (dữ liệu cũ) thì lấy độ nhớ cao hơn', () {
      final merged = mergeCards(
        [VocabCard(1, 'a', 'x', '', '', box: 1)],
        [VocabCard(1, 'a', 'x', '', '', box: 3)],
      );
      expect(merged.single.box, 3);
    });

    test('VocabCard tự ghi nhận thời điểm khi đổi box / saved', () async {
      final c = VocabCard(1, 'a', 'x', '', '');
      expect(c.updatedAtMs, 0);
      c.box = 2;
      expect(c.updatedAtMs, greaterThan(0));
      final t = c.updatedAtMs;
      c.saved = true;
      expect(c.updatedAtMs, greaterThanOrEqualTo(t));
      // đổi sang cùng giá trị thì không tính là sửa
      final d = VocabCard(2, 'b', 'y', '', '', box: 1);
      d.box = 1;
      expect(d.updatedAtMs, 0);
    });

    test('mergeProgress lấy XP/số bài lớn hơn và chuỗi ngày của phía học gần nhất', () {
      final local = _state(xp: 100, done: 5, lastStudy: '2026-12-01', streak: 2);
      final cloud = _state(xp: 80, done: 7, lastStudy: '2026-12-10', streak: 9);
      final m = mergeProgress(local, cloud);
      expect(m.xp, 100);
      expect(m.done, 7);
      expect(m.streak, 9);
      expect(m.lastStudy, '2026-12-10');
    });
  });
}
