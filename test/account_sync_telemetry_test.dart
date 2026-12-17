import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ungdunghoctienganh/core/password_hasher.dart';
import 'package:ungdunghoctienganh/database/database_helper.dart';
import 'package:ungdunghoctienganh/services/account_service.dart';
import 'package:ungdunghoctienganh/services/history_sync_service.dart';
import 'package:ungdunghoctienganh/services/telemetry_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    PasswordHasher.iterations = 1000; // test chạy nhanh
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    await db.execute('PRAGMA foreign_keys = ON');
    await DatabaseHelper.instance.createSchemaOnlyForTest(db);
    await DatabaseHelper.instance.seedMissingLessonsOnDb(db);
    DatabaseHelper.instance.useDatabaseForTest(db);
  });

  group('AccountService (chưa đăng nhập đám mây)', () {
    test('đổi mật khẩu: sai mật khẩu cũ bị từ chối, đúng thì đăng nhập bằng mật khẩu mới', () async {
      final s = await DatabaseHelper.instance.register('A', 'a@mail.com', '123456');

      var r = await AccountService.instance.changePassword(
          userId: s.userId, oldPassword: 'sai-roi', newPassword: 'matkhaumoi');
      expect(r.ok, isFalse);

      r = await AccountService.instance.changePassword(
          userId: s.userId, oldPassword: '123456', newPassword: '123');
      expect(r.ok, isFalse, reason: 'mật khẩu mới quá ngắn');

      r = await AccountService.instance.changePassword(
          userId: s.userId, oldPassword: '123456', newPassword: 'matkhaumoi');
      expect(r.ok, isTrue);

      await DatabaseHelper.instance.login('a@mail.com', 'matkhaumoi');
      expect(() => DatabaseHelper.instance.login('a@mail.com', '123456'),
          throwsA(isA<AuthException>()));
    });

    test('xóa tài khoản: cần đúng mật khẩu, xóa hết dữ liệu trong SQLite', () async {
      final s = await DatabaseHelper.instance.register('B', 'b@mail.com', '123456');

      var r = await AccountService.instance
          .deleteAccount(userId: s.userId, password: 'sai-roi');
      expect(r.ok, isFalse);
      expect(await DatabaseHelper.instance.emailOf(s.userId), 'b@mail.com');

      r = await AccountService.instance
          .deleteAccount(userId: s.userId, password: '123456');
      expect(r.ok, isTrue);
      expect(await DatabaseHelper.instance.emailOf(s.userId), isNull);
      expect(await DatabaseHelper.instance.loadState(s.userId), isNull);
      expect(() => DatabaseHelper.instance.login('b@mail.com', '123456'),
          throwsA(isA<AuthException>()));
    });

    test('quên mật khẩu: email sai định dạng bị từ chối trước khi gọi mạng', () async {
      final r = await AccountService.instance.sendPasswordReset('khong-phai-email');
      expect(r.ok, isFalse);
    });
  });

  group('HistorySyncService (hàng đợi khi chưa gửi được)', () {
    test('bản ghi được xếp hàng đợi, xóa theo tài khoản', () async {
      final h = HistorySyncService.instance;
      await h.lessonHistory(
          userId: 7, baiHocId: 1, seconds: 60, xp: 20, right: 8, wrong: 0, perfect: true);
      await h.lessonHistory(
          userId: 7, baiHocId: 2, seconds: 50, xp: 15, right: 7, wrong: 1, perfect: false);
      expect(await h.pendingCount(), 2);

      await h.clearOutboxFor(7);
      expect(await h.pendingCount(), 0);
    });

    test('tắt lưu hội thoại AI thì không xếp hàng đợi', () async {
      final h = HistorySyncService.instance;
      await h.setAiLogEnabled(false);
      await h.aiConversationTurn(
          userId: 7,
          scenarioId: 'hotel',
          userText: 'hi',
          aiReply: 'hello',
          correction: '',
          score: 90,
          provider: 'x');
      expect(await h.pendingCount(), 0);
      await h.setAiLogEnabled(true);
    });
  });

  group('TelemetryService', () {
    test('sanitizeProps cắt ngắn, giới hạn số khóa và bỏ kiểu lạ', () {
      final out = sanitizeProps({
        'a': 'x' * 500,
        'b': 3,
        'c': true,
        'd': null,
        for (var i = 0; i < 20; i++) 'k$i': i,
      }, maxKeys: 5, maxLen: 10);
      expect(out.length, 5);
      expect((out['a'] as String).length, 10);
      expect(out.containsKey('d'), isFalse);
    });

    test('chưa đồng ý thì không ghi gì; đồng ý rồi mới ghi và bỏ lỗi trùng', () async {
      final t = TelemetryService.instance;
      await t.setConsent(false);
      t.recordError(StateError('boom'), StackTrace.current);
      t.logEvent('lesson_complete');
      expect(t.queueLength, 0);

      await t.setConsent(true);
      t.recordError(StateError('boom'), StackTrace.current, context: 'test');
      t.recordError(StateError('boom'), StackTrace.current, context: 'test'); // trùng
      t.logEvent('lesson_complete', {'lesson': 1});
      expect(t.queueLength, 2);

      await t.flush(); // chưa có Firebase nên giữ lại, đồng thời hủy bộ hẹn giờ
      await t.setConsent(false); // tắt -> xóa hàng đợi
      expect(t.queueLength, 0);
    });
  });
}
