import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ungdunghoctienganh/core/password_hasher.dart';
import 'package:ungdunghoctienganh/data/lesson_data.dart';
import 'package:ungdunghoctienganh/database/database_helper.dart';
import 'package:ungdunghoctienganh/database/models/bai_hoc_model.dart';
import 'package:ungdunghoctienganh/database/models/nguoi_dung_model.dart';
import 'package:ungdunghoctienganh/firebase/firebase_service.dart';
import 'package:ungdunghoctienganh/models/app_state.dart';
import 'package:ungdunghoctienganh/models/prefs.dart';
import 'package:ungdunghoctienganh/models/vocab_card.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    PasswordHasher.iterations = 1000; // test chạy nhanh
  });

  group('Khôi phục CloudAccountSnapshot vào SQLite & chống trùng lặp', () {
    test('upsertCloudUserAndRestoreOnDb khôi phục đủ dữ liệu và chạy 2 lần không trùng', () async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(() => db.close());

      await db.execute('PRAGMA foreign_keys = ON');
      await DatabaseHelper.instance.createSchemaOnlyForTest(db);
      await DatabaseHelper.instance.seedMissingLessonsOnDb(db);

      final cloudState = AppState(
        userId: 0,
        name: 'Tuan Khang',
        prefs: const Prefs('Elementary', 'Travel', 15),
        xp: 240,
        hearts: 4,
        streak: 5,
        done: 3,
        lastStudy: '2026-12-10',
        loggedIn: true,
        cards: [
          VocabCard(
            1,
            'Coffee',
            'Cà phê',
            '/ˈkɒfi/',
            'I would like a coffee.',
            saved: true,
            box: 2,
            dueAtMs: 1796870000000,
          ),
          VocabCard(
            2,
            'Passport',
            'Hộ chiếu',
            '/ˈpɑːspɔːt/',
            'Show your passport.',
            saved: false,
            box: 1,
            dueAtMs: 1796870000000,
          ),
        ],
        dayKey: '2026-12-10',
        dLessons: 2,
        dXp: 40,
        dReviews: 3,
        lessonsDone: 3,
        perfectLessons: 1,
      );

      final snapshot = CloudAccountSnapshot(
        state: cloudState,
        email: 'khang@huit.edu.vn',
        uid: 'uid_khang_001',
        lessonHistory: const [
          CloudLessonHistoryItem(
            baiHocId: 1,
            ngay: '2026-12-10',
            thoiGianGiay: 95,
            xpNhan: 25,
            soCauDung: 8,
            soCauSai: 0,
            hoanHao: true,
          ),
          CloudLessonHistoryItem(
            baiHocId: 2,
            ngay: '2026-12-10',
            thoiGianGiay: 110,
            xpNhan: 20,
            soCauDung: 7,
            soCauSai: 1,
            hoanHao: false,
          ),
        ],
        testResults: const [
          CloudTestResultItem(
            loai: 'final',
            ngay: '2026-12-10',
            thoiDiem: 1796871111000,
            soCauDung: 17,
            tongSoCau: 20,
            phanTram: 85,
            thoiGianGiay: 240,
            kyNang: {'Reading': 90, 'Listening': 80, 'Writing': 85},
          ),
        ],
        speakingHistory: const [
          CloudSpeakingHistoryItem(
            loai: 'pronounce',
            cauMau: 'I want to learn English',
            cauNhanDien: 'I want to learn English',
            diem: 100,
            dat: true,
            cheDoDemo: false,
            thoiDiem: 1796872222000,
            ngay: '2026-12-10',
          ),
        ],
      );

      // Lần 1: giả lập máy mới chưa có tài khoản trong SQLite
      final restored1 = await DatabaseHelper.instance.upsertCloudUserAndRestoreOnDb(
        db,
        email: 'khang@huit.edu.vn',
        password: 'Password123',
        snapshot: snapshot,
      );
      expect(restored1.userId, greaterThan(0));
      expect(restored1.done, 3);
      expect(restored1.xp, 240);
      expect(restored1.streak, 5);
      expect(restored1.cards.length, 2);

      // Lần 2: chạy lại lần nữa để kiểm tra chống trùng lặp
      final restored2 = await DatabaseHelper.instance.upsertCloudUserAndRestoreOnDb(
        db,
        email: 'khang@huit.edu.vn',
        password: 'Password123',
        snapshot: snapshot,
      );
      expect(restored2.userId, restored1.userId);

      final users = await db.query('NguoiDung');
      final cards = await db.query('SoTuVung', where: 'nguoiDungId = ?', whereArgs: [restored1.userId]);
      final lh = await db.query('LichSuBaiHoc', where: 'nguoiDungId = ?', whereArgs: [restored1.userId]);
      final tr = await db.query('KetQuaKiemTra', where: 'nguoiDungId = ?', whereArgs: [restored1.userId]);
      final sp = await db.query('LichSuLuyenNoi', where: 'nguoiDungId = ?', whereArgs: [restored1.userId]);

      expect(users.length, 1);
      expect(cards.length, 2);
      expect(lh.length, 2, reason: 'Chạy restore 2 lần không được tạo trùng LichSuBaiHoc');
      expect(tr.length, 1, reason: 'Chạy restore 2 lần không được tạo trùng KetQuaKiemTra');
      expect(sp.length, 1, reason: 'Chạy restore 2 lần không được tạo trùng LichSuLuyenNoi');
    });
  });

  group('Nâng cấp DB v2 -> v3 giữ nguyên dữ liệu người dùng', () {
    test('seedMissingLessonsOnDb chỉ thêm Bài 9-16, không xóa tài khoản hay tiến độ cũ', () async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(() => db.close());

      await db.execute('PRAGMA foreign_keys = ON');
      await DatabaseHelper.instance.createSchemaOnlyForTest(db);

      // Giả lập trạng thái DB v2: chỉ mới có 8 bài gốc và 1 người dùng đã học xong 4 bài
      for (var i = 0; i < 8; i++) {
        await db.insert(
          'BaiHoc',
          BaiHocModel(id: i + 1, tieuDe: lessons[i].title, thuTu: i).toMap(),
        );
      }
      final uid = await db.insert(
        'NguoiDung',
        NguoiDungModel(
          ten: 'Quoc Huy',
          email: 'huy@huit.edu.vn',
          // hash SHA-256 kiểu cũ: kiểm tra đường nâng cấp tài khoản cũ
          matKhauHash: sha256
              .convert(utf8.encode('huy@huit.edu.vn:123456'))
              .toString(),
          ngayTao: '2026-12-01',
          dangDangNhap: true,
        ).toMap(),
      );
      await db.insert('HoSoHocTap', {
        'nguoiDungId': uid,
        'capDo': 'Beginner',
        'mucTieu': 'Career',
        'phutMoiNgay': 10,
        'xp': 180,
        'tim': 5,
        'thoiGianHoiTim': 0,
        'chuoi': 4,
        'baiDaXong': 4,
        'ngayHocCuoi': '2026-12-09',
        'ngayDem': '2026-12-09',
        'baiHomNay': 1,
        'xpHomNay': 20,
        'onHomNay': 0,
        'tongSoBai': 4,
        'baiHoanHao': 2,
      });

      // Chạy nâng cấp lên v3 (thêm bài còn thiếu)
      await DatabaseHelper.instance.seedMissingLessonsOnDb(db);

      final baiHocRows = await db.query('BaiHoc', orderBy: 'id');
      final cauHoiRows = await db.query('CauHoi');
      final userRows = await db.query('NguoiDung', where: 'id = ?', whereArgs: [uid]);
      final profileRows = await db.query('HoSoHocTap', where: 'nguoiDungId = ?', whereArgs: [uid]);

      expect(baiHocRows.length, 45, reason: 'Phải bổ sung đủ 45 bài học');
      expect(cauHoiRows.length, 360, reason: 'Phải có đủ 45 × 8 = 360 câu hỏi');
      expect(userRows.length, 1);
      expect(userRows.first['ten'], 'Quoc Huy');
      expect(profileRows.first['xp'], 180, reason: 'XP cũ không được mất');
      expect(profileRows.first['baiDaXong'], 4, reason: 'Tiến độ bài đã học không được mất');
    });
  });
}
