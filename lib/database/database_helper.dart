import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/daily_review.dart';
import '../core/password_hasher.dart';
import '../data/lesson_data.dart';
import '../data/vocab_data.dart';
import '../firebase/firebase_service.dart';
import '../models/app_state.dart';
import '../models/lesson.dart';
import '../models/prefs.dart';
import '../models/question.dart';
import 'models/bai_hoc_model.dart';
import 'models/cap_ghep_tu_model.dart';
import 'models/cau_hoi_model.dart';
import 'models/ket_qua_kiem_tra_model.dart';
import 'models/ho_so_hoc_tap_model.dart';
import 'models/lich_su_bai_hoc_model.dart';
import 'models/lich_su_luyen_noi_model.dart';
import 'models/lich_su_tra_loi_model.dart';
import 'models/lua_chon_model.dart';
import 'models/nguoi_dung_model.dart';
import 'models/nhac_hoc_model.dart';
import 'models/so_tu_vung_model.dart';
import 'models/tu_sap_xep_model.dart';
import 'models/tu_vung_model.dart';
import '../data/learning_tracks.dart';

/// Lỗi đăng ký / đăng nhập có thông báo hiển thị được cho người dùng
class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
  @override
  String toString() => message;
}

/// Toàn bộ dữ liệu của app nằm trong một file SQLite (hoạt động cả khi không có mạng).
/// 14 bảng: NguoiDung, HoSoHocTap, NhacHoc, BaiHoc, CauHoi, LuaChon, CapGhepTu,
/// TuSapXep, TuVung, SoTuVung, LichSuBaiHoc, LichSuTraLoi, LichSuLuyenNoi,
/// KetQuaKiemTra (v2: kết quả bài kiểm tra cuối khoá).
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'english_app.db';
  static const _dbVersion = 5;

  Future<Database>? _opening;
  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      // bật khóa ngoại cho mọi kết nối
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (d) async {
        // chuẩn hóa email cũ (cột email đã COLLATE NOCASE nên không gây trùng)
        await d.execute('UPDATE NguoiDung SET email = lower(trim(email))');
        await seedMissingLessonsOnDb(d);
      },
    );
  }

  /// Mã câu hỏi cố định theo vị trí trong lesson_data.dart (bài 0..7, câu 0..7)
  static int cauHoiId(int lessonIndex, int questionIndex) =>
      (lessonIndex + 1) * 100 + questionIndex + 1;

  /// Kỹ năng tương ứng với từng dạng bài (dùng cho biểu đồ "Skill balance")
  static String skillOf(QType t) {
    switch (t) {
      case QType.listenType:
        return 'Listening';
      case QType.order:
        return 'Writing';
      case QType.choice:
      case QType.match:
      case QType.fill:
        return 'Reading';
    }
  }

  // ------------------------------------------------------------------ tạo bảng

  /// Bảng thêm ở phiên bản 2 (dùng cho cả máy mới lẫn máy nâng cấp từ bản 1)
  static const _testTableSql = '''CREATE TABLE KetQuaKiemTra (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nguoiDungId INTEGER NOT NULL REFERENCES NguoiDung(id) ON DELETE CASCADE,
      loai TEXT NOT NULL,
      ngay TEXT NOT NULL,
      thoiDiem INTEGER NOT NULL,
      soCauDung INTEGER NOT NULL,
      tongSoCau INTEGER NOT NULL,
      phanTram INTEGER NOT NULL,
      thoiGianGiay INTEGER NOT NULL,
      chiTiet TEXT NOT NULL DEFAULT '{}'
    )''';
  static const _testIndexSql =
      'CREATE INDEX idx_kqkt_nguoi ON KetQuaKiemTra(nguoiDungId, loai)';

  static const _schema = <String>[
    '''CREATE TABLE NguoiDung (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      ten TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE COLLATE NOCASE,
      matKhauHash TEXT NOT NULL,
      ngayTao TEXT NOT NULL,
      dangDangNhap INTEGER NOT NULL DEFAULT 0
    )''',
    '''CREATE TABLE HoSoHocTap (
      nguoiDungId INTEGER PRIMARY KEY REFERENCES NguoiDung(id) ON DELETE CASCADE,
      capDo TEXT NOT NULL,
      mucTieu TEXT NOT NULL,
      phutMoiNgay INTEGER NOT NULL,
      xp INTEGER NOT NULL DEFAULT 0,
      tim INTEGER NOT NULL DEFAULT 5,
      thoiGianHoiTim INTEGER NOT NULL DEFAULT 0,
      chuoi INTEGER NOT NULL DEFAULT 0,
      baiDaXong INTEGER NOT NULL DEFAULT 0,
      ngayHocCuoi TEXT NOT NULL DEFAULT '',
      ngayDem TEXT NOT NULL DEFAULT '',
      baiHomNay INTEGER NOT NULL DEFAULT 0,
      xpHomNay INTEGER NOT NULL DEFAULT 0,
      onHomNay INTEGER NOT NULL DEFAULT 0,
      tongSoBai INTEGER NOT NULL DEFAULT 0,
      baiHoanHao INTEGER NOT NULL DEFAULT 0,
      tienDoMucTieu TEXT NOT NULL DEFAULT '{}'
    )''',
    '''CREATE TABLE NhacHoc (
      nguoiDungId INTEGER PRIMARY KEY REFERENCES NguoiDung(id) ON DELETE CASCADE,
      bat INTEGER NOT NULL DEFAULT 0,
      gio INTEGER NOT NULL DEFAULT 19,
      phut INTEGER NOT NULL DEFAULT 0
    )''',
    '''CREATE TABLE BaiHoc (
      id INTEGER PRIMARY KEY,
      tieuDe TEXT NOT NULL,
      thuTu INTEGER NOT NULL,
      phienBan INTEGER NOT NULL DEFAULT 1
    )''',
    '''CREATE TABLE CauHoi (
      id INTEGER PRIMARY KEY,
      baiHocId INTEGER NOT NULL REFERENCES BaiHoc(id) ON DELETE CASCADE,
      thuTu INTEGER NOT NULL,
      loai TEXT NOT NULL,
      noiDung TEXT NOT NULL,
      dapAn TEXT NOT NULL DEFAULT '',
      cauPhatAm TEXT,
      cauViet TEXT NOT NULL DEFAULT '',
      tuLuuJson TEXT NOT NULL DEFAULT '[]'
    )''',
    '''CREATE TABLE LuaChon (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cauHoiId INTEGER NOT NULL REFERENCES CauHoi(id) ON DELETE CASCADE,
      thuTu INTEGER NOT NULL,
      noiDung TEXT NOT NULL
    )''',
    '''CREATE TABLE CapGhepTu (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cauHoiId INTEGER NOT NULL REFERENCES CauHoi(id) ON DELETE CASCADE,
      thuTu INTEGER NOT NULL,
      en TEXT NOT NULL,
      vi TEXT NOT NULL
    )''',
    '''CREATE TABLE TuSapXep (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cauHoiId INTEGER NOT NULL REFERENCES CauHoi(id) ON DELETE CASCADE,
      thuTu INTEGER NOT NULL,
      tu TEXT NOT NULL
    )''',
    '''CREATE TABLE TuVung (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      en TEXT NOT NULL UNIQUE COLLATE NOCASE,
      vi TEXT NOT NULL,
      ipa TEXT NOT NULL DEFAULT '',
      viDu TEXT NOT NULL DEFAULT ''
    )''',
    '''CREATE TABLE SoTuVung (
      nguoiDungId INTEGER NOT NULL REFERENCES NguoiDung(id) ON DELETE CASCADE,
      id INTEGER NOT NULL,
      thuTu INTEGER NOT NULL DEFAULT 0,
      tuVungId INTEGER REFERENCES TuVung(id) ON DELETE SET NULL,
      en TEXT NOT NULL,
      vi TEXT NOT NULL,
      ipa TEXT NOT NULL DEFAULT '',
      viDu TEXT NOT NULL DEFAULT '',
      daLuu INTEGER NOT NULL DEFAULT 0,
      hop INTEGER NOT NULL DEFAULT 0,
      hanOnMs INTEGER NOT NULL,
      capNhatMs INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (nguoiDungId, id)
    )''',
    '''CREATE TABLE LichSuBaiHoc (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nguoiDungId INTEGER NOT NULL REFERENCES NguoiDung(id) ON DELETE CASCADE,
      baiHocId INTEGER NOT NULL REFERENCES BaiHoc(id),
      ngay TEXT NOT NULL,
      thoiGianGiay INTEGER NOT NULL,
      xpNhan INTEGER NOT NULL,
      soCauDung INTEGER NOT NULL,
      soCauSai INTEGER NOT NULL,
      hoanHao INTEGER NOT NULL DEFAULT 0
    )''',
    '''CREATE TABLE LichSuTraLoi (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nguoiDungId INTEGER NOT NULL REFERENCES NguoiDung(id) ON DELETE CASCADE,
      cauHoiId INTEGER NOT NULL REFERENCES CauHoi(id),
      kyNang TEXT NOT NULL,
      dung INTEGER NOT NULL,
      thoiDiem INTEGER NOT NULL
    )''',
    '''CREATE TABLE LichSuLuyenNoi (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nguoiDungId INTEGER NOT NULL REFERENCES NguoiDung(id) ON DELETE CASCADE,
      loai TEXT NOT NULL,
      cauMau TEXT NOT NULL,
      cauNhanDien TEXT NOT NULL DEFAULT '',
      diem INTEGER NOT NULL,
      dat INTEGER NOT NULL,
      cheDoDemo INTEGER NOT NULL DEFAULT 0,
      thoiDiem INTEGER NOT NULL,
      ngay TEXT NOT NULL
    )''',
    'CREATE INDEX idx_lsbh_nguoi_ngay ON LichSuBaiHoc(nguoiDungId, ngay)',
    'CREATE INDEX idx_lstl_nguoi ON LichSuTraLoi(nguoiDungId, kyNang)',
    'CREATE INDEX idx_lsln_nguoi ON LichSuLuyenNoi(nguoiDungId, cheDoDemo)',
    _testTableSql,
    _testIndexSql,
  ];

  Future<void> _onCreate(Database db, int version) async {
    for (final sql in _schema) {
      await db.execute(sql);
    }
    await _seed(db);
  }

  /// Gắn một Database có sẵn (ví dụ in-memory) cho unit test đăng ký/đăng nhập.
  @visibleForTesting
  void useDatabaseForTest(Database db) {
    _opening = Future<Database>.value(db);
  }

  /// Tạo bảng schema chuẩn (không seed) phục vụ unit test nâng cấp v2 -> v3 và khôi phục Cloud.
  @visibleForTesting
  Future<void> createSchemaOnlyForTest(Database db) async {
    for (final sql in _schema) {
      await db.execute(sql);
    }
  }

  /// Nâng cấp từ bản cũ: giữ nguyên dữ liệu người dùng, chỉ thêm bảng/bài học mới.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(_testTableSql);
      await db.execute(_testIndexSql);
    }
    if (oldVersion < 4) {
      // v4: nội dung bài học đọc từ SQLite (từ lưu, phiên bản) + dấu thời gian từng thẻ từ vựng
      await db.execute(
          "ALTER TABLE CauHoi ADD COLUMN tuLuuJson TEXT NOT NULL DEFAULT '[]'");
      await db.execute(
          'ALTER TABLE BaiHoc ADD COLUMN phienBan INTEGER NOT NULL DEFAULT 1');
      await db.execute(
          'ALTER TABLE SoTuVung ADD COLUMN capNhatMs INTEGER NOT NULL DEFAULT 0');
      if (oldVersion >= 3) {
        // máy đã có bài học từ bản 3: bổ sung `tuLuuJson` cho các câu hỏi hiện có
        for (var li = 0; li < seedLessons.length; li++) {
          for (var qi = 0; qi < seedLessons[li].questions.length; qi++) {
            await db.update(
              'CauHoi',
              {'tuLuuJson': jsonEncode(seedLessons[li].questions[qi].save)},
              where: 'id = ?',
              whereArgs: [cauHoiId(li, qi)],
            );
          }
        }
      }
    }
    if (oldVersion < 3) {
      await seedMissingLessonsOnDb(db);
    } else if (oldVersion < 5) {
      // v5: thêm 15 bài riêng theo mục tiêu (id 31-45); không đụng dữ liệu người dùng
      await seedMissingLessonsOnDb(db);
    }
    if (oldVersion < 5) {
      // v5: lộ trình theo mục tiêu. Thêm cột tiến độ từng mục tiêu rồi quy đổi số bài
      // đã học (tính theo thứ tự cũ) sang thứ tự lộ trình để không ai bị lệch tiến độ.
      try {
        await db.execute(
            "ALTER TABLE HoSoHocTap ADD COLUMN tienDoMucTieu TEXT NOT NULL DEFAULT '{}'");
      } catch (_) {
        // cột đã có (máy tạo mới bằng bản v5): bỏ qua
      }
      final rows = await db
          .query('HoSoHocTap', columns: ['nguoiDungId', 'mucTieu', 'baiDaXong']);
      for (final r in rows) {
        await db.update(
          'HoSoHocTap',
          {
            'baiDaXong': migrateLegacyDone(
                (r['mucTieu'] as String?) ?? 'Travel', (r['baiDaXong'] as int?) ?? 0),
          },
          where: 'nguoiDungId = ?',
          whereArgs: [r['nguoiDungId']],
        );
      }
    }
  }

  static Map<String, int> _decodeProgress(String raw) {
    try {
      final j = jsonDecode(raw);
      if (j is Map) {
        return {
          for (final e in j.entries)
            if (e.value is num) e.key.toString(): (e.value as num).toInt(),
        };
      }
    } catch (_) {}
    return <String, int>{};
  }

  /// Chỉ bổ sung các bài học, câu hỏi và từ vựng còn thiếu vào SQLite (INSERT OR IGNORE),
  /// tuyệt đối không xóa/ghi đè dữ liệu người dùng hiện có.
  Future<void> seedMissingLessonsOnDb(Database db) async {
    const ignore = ConflictAlgorithm.ignore;
    final existingLessons = {
      for (final r in await db.query('BaiHoc', columns: ['id']))
        (r['id'] as num).toInt()
    };
    final existingQuestions = {
      for (final r in await db.query('CauHoi', columns: ['id']))
        (r['id'] as num).toInt()
    };

    // Bài đã được cập nhật từ Firestore (phienBan > 1): không nạp lại câu hỏi gốc đã bị bỏ/sửa
    final cloudManaged = {
      for (final r in await db.query('BaiHoc', columns: ['id'], where: 'phienBan > 1'))
        (r['id'] as num).toInt()
    };

    final b = db.batch();
    for (var li = 0; li < seedLessons.length; li++) {
      final lesson = seedLessons[li];
      final baiHocId = li + 1;
      if (cloudManaged.contains(baiHocId)) continue;
      if (!existingLessons.contains(baiHocId)) {
        b.insert(
          'BaiHoc',
          BaiHocModel(id: baiHocId, tieuDe: lesson.title, thuTu: li).toMap(),
          conflictAlgorithm: ignore,
        );
      }

      for (var qi = 0; qi < lesson.questions.length; qi++) {
        final q = lesson.questions[qi];
        final id = cauHoiId(li, qi);
        if (!existingQuestions.contains(id)) {
          b.insert(
            'CauHoi',
            CauHoiModel(
              id: id,
              baiHocId: baiHocId,
              thuTu: qi,
              loai: q.type.name,
              noiDung: q.prompt,
              dapAn: q.type == QType.order ? q.words.join(' ') : q.answer,
              cauPhatAm: q.say,
              cauViet: q.sentence,
              tuLuuJson: jsonEncode(q.save),
            ).toMap(),
            conflictAlgorithm: ignore,
          );
          for (var k = 0; k < q.options.length; k++) {
            b.insert(
              'LuaChon',
              LuaChonModel(cauHoiId: id, thuTu: k, noiDung: q.options[k]).toMap(),
              conflictAlgorithm: ignore,
            );
          }
          for (var k = 0; k < q.pairs.length; k++) {
            b.insert(
              'CapGhepTu',
              CapGhepTuModel(
                cauHoiId: id,
                thuTu: k,
                en: q.pairs[k][0],
                vi: q.pairs[k][1],
              ).toMap(),
              conflictAlgorithm: ignore,
            );
          }
          for (var k = 0; k < q.words.length; k++) {
            b.insert(
              'TuSapXep',
              TuSapXepModel(cauHoiId: id, thuTu: k, tu: q.words[k]).toMap(),
              conflictAlgorithm: ignore,
            );
          }
        }
        for (final w in q.save) {
          b.insert(
            'TuVung',
            TuVungModel(en: w[0], vi: w[1], ipa: w[2], viDu: w[3]).toMap(),
            conflictAlgorithm: ignore,
          );
        }
        for (final pr in q.pairs) {
          b.insert(
            'TuVung',
            TuVungModel(en: pr[0], vi: pr[1]).toMap(),
            conflictAlgorithm: ignore,
          );
        }
      }
    }
    await b.commit(noResult: true);
  }

  /// Nạp dữ liệu bài học và từ điển từ lesson_data.dart / vocab_data.dart
  Future<void> _seed(Database db) async {
    final b = db.batch();
    const ignore = ConflictAlgorithm.ignore;

    for (var li = 0; li < seedLessons.length; li++) {
      final lesson = seedLessons[li];
      b.insert('BaiHoc',
          BaiHocModel(id: li + 1, tieuDe: lesson.title, thuTu: li).toMap());

      for (var qi = 0; qi < lesson.questions.length; qi++) {
        final q = lesson.questions[qi];
        final id = cauHoiId(li, qi);
        b.insert(
            'CauHoi',
            CauHoiModel(
              id: id,
              baiHocId: li + 1,
              thuTu: qi,
              loai: q.type.name,
              noiDung: q.prompt,
              dapAn: q.type == QType.order ? q.words.join(' ') : q.answer,
              cauPhatAm: q.say,
              cauViet: q.sentence,
              tuLuuJson: jsonEncode(q.save),
            ).toMap());

        for (var k = 0; k < q.options.length; k++) {
          b.insert('LuaChon',
              LuaChonModel(cauHoiId: id, thuTu: k, noiDung: q.options[k]).toMap());
        }
        for (var k = 0; k < q.pairs.length; k++) {
          b.insert(
              'CapGhepTu',
              CapGhepTuModel(
                      cauHoiId: id, thuTu: k, en: q.pairs[k][0], vi: q.pairs[k][1])
                  .toMap());
        }
        for (var k = 0; k < q.words.length; k++) {
          b.insert('TuSapXep',
              TuSapXepModel(cauHoiId: id, thuTu: k, tu: q.words[k]).toMap());
        }
      }
    }

    // Từ điển: ưu tiên từ có phiên âm + ví dụ (khai báo ở `save`), sau đó từ mẫu,
    // cuối cùng là các cặp ghép từ. Từ trùng (không phân biệt hoa/thường) chỉ lấy lần đầu.
    for (final lesson in seedLessons) {
      for (final q in lesson.questions) {
        for (final w in q.save) {
          b.insert('TuVung',
              TuVungModel(en: w[0], vi: w[1], ipa: w[2], viDu: w[3]).toMap(),
              conflictAlgorithm: ignore);
        }
      }
    }
    for (final c in starterCards()) {
      b.insert('TuVung',
          TuVungModel(en: c.en, vi: c.vi, ipa: c.ipa, viDu: c.example).toMap(),
          conflictAlgorithm: ignore);
    }
    for (final lesson in seedLessons) {
      for (final q in lesson.questions) {
        for (final pr in q.pairs) {
          b.insert('TuVung', TuVungModel(en: pr[0], vi: pr[1]).toMap(),
              conflictAlgorithm: ignore);
        }
      }
    }
    await b.commit(noResult: true);
  }

  // ---------------------------------------------------------- đăng ký / đăng nhập

  /// Tạo tài khoản + hồ sơ học tập mới (chưa đánh dấu "đang đăng nhập"; RootScreen
  /// làm việc đó sau khi người dùng chọn xong mục tiêu ở onboarding).
  /// Ném [AuthException] nếu email đã được dùng.
  Future<AppState> register(String ten, String email, String password) async {
    final d = await database;
    final mail = normalizeEmail(email);
    final hash = await PasswordHasher.hash(password); // băm ngoài transaction
    try {
      return await d.transaction((txn) async {
        final exists = await txn.query('NguoiDung',
            columns: ['id'], where: 'email = ?', whereArgs: [mail], limit: 1);
        if (exists.isNotEmpty) {
          throw const AuthException('Email này đã được đăng ký. Hãy chuyển sang Đăng nhập.');
        }
        final id = await txn.insert(
            'NguoiDung',
            NguoiDungModel(
              ten: ten,
              email: mail,
              matKhauHash: hash,
              ngayTao: AppState.dayOf(DateTime.now()),
            ).toMap());
        final s = AppState.newUser(userId: id, name: ten); // loggedIn = false cho tới khi xong onboarding
        await _writeState(txn, s);
        return s;
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const AuthException('Email này đã được đăng ký. Hãy chuyển sang Đăng nhập.');
      }
      rethrow;
    }
  }

  /// Đối chiếu email + mật khẩu băm. Sai thì ném [AuthException].
  Future<AppState> login(String email, String password) async {
    final d = await database;
    final mail = normalizeEmail(email);
    final rows = await d.query('NguoiDung',
        where: 'email = ?', whereArgs: [mail], limit: 1);
    if (rows.isEmpty) throw const AuthException('Sai email hoặc mật khẩu.');
    final user = NguoiDungModel.fromMap(rows.first);
    if (!await PasswordHasher.verify(password, user.matKhauHash, email: mail)) {
      throw const AuthException('Sai email hoặc mật khẩu.');
    }
    if (PasswordHasher.needsRehash(user.matKhauHash)) {
      // nâng cấp hash SHA-256 cũ lên PBKDF2 một cách trong suốt
      await d.update('NguoiDung',
          {'matKhauHash': await PasswordHasher.hash(password)},
          where: 'id = ?', whereArgs: [user.id]);
    }
    await d.update('NguoiDung', {'dangDangNhap': 0});
    await d.update('NguoiDung', {'dangDangNhap': 1},
        where: 'id = ?', whereArgs: [user.id]);
    final s = await loadState(user.id!);
    if (s == null) {
      throw const AuthException('Không đọc được dữ liệu. Vui lòng thử lại.');
    }
    s.loggedIn = true;
    return s;
  }

  // ------------------------------------------------------- đọc / ghi trạng thái

  /// Trạng thái của người đang đăng nhập (null nếu chưa ai đăng nhập)
  Future<AppState?> loadActiveState() async {
    final d = await database;
    final rows = await d.query('NguoiDung',
        columns: ['id'], where: 'dangDangNhap = 1', limit: 1);
    if (rows.isEmpty) return null;
    return loadState(rows.first['id'] as int);
  }

  Future<AppState?> loadState(int userId) async {
    final d = await database;
    final u = await d.query('NguoiDung',
        where: 'id = ?', whereArgs: [userId], limit: 1);
    final h = await d.query('HoSoHocTap',
        where: 'nguoiDungId = ?', whereArgs: [userId], limit: 1);
    if (u.isEmpty || h.isEmpty) return null;
    final n = await d.query('NhacHoc',
        where: 'nguoiDungId = ?', whereArgs: [userId], limit: 1);
    final c = await d.query('SoTuVung',
        where: 'nguoiDungId = ?', whereArgs: [userId], orderBy: 'thuTu');

    final user = NguoiDungModel.fromMap(u.first);
    final hs = HoSoHocTapModel.fromMap(h.first);
    final nh = n.isEmpty ? null : NhacHocModel.fromMap(n.first);
    return AppState(
      userId: userId,
      name: user.ten,
      prefs: Prefs(hs.capDo, hs.mucTieu, hs.phutMoiNgay),
      xp: hs.xp,
      hearts: hs.tim,
      thoiGianHoiTim: hs.thoiGianHoiTim,
      streak: hs.chuoi,
      done: hs.baiDaXong,
      lastStudy: hs.ngayHocCuoi,
      loggedIn: user.dangDangNhap,
      cards: [for (final r in c) SoTuVungModel.fromMap(r).toCard()],
      dayKey: hs.ngayDem,
      dLessons: hs.baiHomNay,
      dXp: hs.xpHomNay,
      dReviews: hs.onHomNay,
      lessonsDone: hs.tongSoBai,
      perfectLessons: hs.baiHoanHao,
      doneByGoal: _decodeProgress(hs.tienDoMucTieu),
      reminderOn: nh?.bat ?? false,
      reminderHour: nh?.gio ?? 19,
      reminderMinute: nh?.phut ?? 0,
    );
  }

  /// Ghi toàn bộ trạng thái của một người dùng vào DB (trong một giao dịch)
  Future<void> saveState(AppState s) async {
    if (s.userId == 0) return; // chưa có tài khoản thì không có gì để lưu
    try {
      final d = await database;
      await d.transaction((txn) => _writeState(txn, s));
    } catch (e) {
      debugPrint('saveState lỗi: $e');
    }
  }

  Future<void> _writeState(DatabaseExecutor txn, AppState s) async {
    await txn.update(
        'NguoiDung', {'ten': s.name, 'dangDangNhap': s.loggedIn ? 1 : 0},
        where: 'id = ?', whereArgs: [s.userId]);
    if (s.loggedIn) {
      // chỉ một người được ở trạng thái "đang đăng nhập"
      await txn.update('NguoiDung', {'dangDangNhap': 0},
          where: 'id <> ?', whereArgs: [s.userId]);
    }
    await txn.insert('HoSoHocTap', HoSoHocTapModel.fromState(s).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    await txn.insert(
        'NhacHoc',
        NhacHocModel(
                nguoiDungId: s.userId,
                bat: s.reminderOn,
                gio: s.reminderHour,
                phut: s.reminderMinute)
            .toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);

    await txn.delete('SoTuVung', where: 'nguoiDungId = ?', whereArgs: [s.userId]);
    for (var i = 0; i < s.cards.length; i++) {
      final m = SoTuVungModel.fromCard(s.userId, i, s.cards[i]).toMap();
      m.remove('tuVungId');
      // gắn với từ điển nếu từ có trong bảng TuVung (không phân biệt hoa/thường)
      final cols = m.keys.toList();
      await txn.rawInsert(
        'INSERT OR REPLACE INTO SoTuVung (${cols.join(', ')}, tuVungId) '
        'VALUES (${List.filled(cols.length, '?').join(', ')}, '
        '(SELECT id FROM TuVung WHERE en = ? COLLATE NOCASE LIMIT 1))',
        [...cols.map((k) => m[k]), s.cards[i].en],
      );
    }
  }

  // ------------------------------------------------------------ nội dung bài học

  /// Phiên bản nội dung hiện có của từng bài trong SQLite (id bài -> phienBan).
  Future<Map<int, int>> lessonVersions() async {
    final d = await database;
    final rows = await d.query('BaiHoc', columns: ['id', 'phienBan']);
    return {
      for (final r in rows) (r['id'] as num).toInt(): (r['phienBan'] as num?)?.toInt() ?? 1
    };
  }

  /// Ghi đè / thêm một bài học (dùng khi tải nội dung mới từ Firestore).
  /// Giữ nguyên các dòng BaiHoc và CauHoi đã có lịch sử làm bài tham chiếu tới (khóa ngoại).
  Future<void> upsertLesson(
      int baiHocId, int order, Lesson lesson, int version) async {
    final d = await database;
    await d.transaction((txn) async {
      final n = await txn.update(
        'BaiHoc',
        {'tieuDe': lesson.title, 'thuTu': order, 'phienBan': version},
        where: 'id = ?',
        whereArgs: [baiHocId],
      );
      if (n == 0) {
        await txn.insert(
            'BaiHoc',
            BaiHocModel(
                    id: baiHocId,
                    tieuDe: lesson.title,
                    thuTu: order,
                    phienBan: version)
                .toMap());
      }
      for (var qi = 0; qi < lesson.questions.length; qi++) {
        final q = lesson.questions[qi];
        final id = cauHoiId(baiHocId - 1, qi);
        final row = CauHoiModel(
          id: id,
          baiHocId: baiHocId,
          thuTu: qi,
          loai: q.type.name,
          noiDung: q.prompt,
          dapAn: q.type == QType.order ? q.words.join(' ') : q.answer,
          cauPhatAm: q.say,
          cauViet: q.sentence,
          tuLuuJson: jsonEncode(q.save),
        ).toMap();
        final upd = Map<String, Object?>.from(row)..remove('id');
        final changed =
            await txn.update('CauHoi', upd, where: 'id = ?', whereArgs: [id]);
        if (changed == 0) await txn.insert('CauHoi', row);
        for (final t in const ['LuaChon', 'CapGhepTu', 'TuSapXep']) {
          await txn.delete(t, where: 'cauHoiId = ?', whereArgs: [id]);
        }
        for (var k = 0; k < q.options.length; k++) {
          await txn.insert('LuaChon',
              LuaChonModel(cauHoiId: id, thuTu: k, noiDung: q.options[k]).toMap());
        }
        for (var k = 0; k < q.pairs.length; k++) {
          if (q.pairs[k].length < 2) continue;
          await txn.insert(
              'CapGhepTu',
              CapGhepTuModel(
                      cauHoiId: id, thuTu: k, en: q.pairs[k][0], vi: q.pairs[k][1])
                  .toMap());
        }
        for (var k = 0; k < q.words.length; k++) {
          await txn.insert('TuSapXep',
              TuSapXepModel(cauHoiId: id, thuTu: k, tu: q.words[k]).toMap());
        }
        for (final w in q.save) {
          if (w.length < 2) continue; // dữ liệu cloud thiếu trường thì bỏ qua
          await txn.insert(
              'TuVung',
              TuVungModel(
                      en: w[0],
                      vi: w[1],
                      ipa: w.length > 2 ? w[2] : '',
                      viDu: w.length > 3 ? w[3] : '')
                  .toMap(),
              conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
      // Bài rút gọn: xóa câu thừa nếu chưa có lịch sử làm bài tham chiếu tới
      for (final t in const ['LuaChon', 'CapGhepTu', 'TuSapXep']) {
        await txn.rawDelete(
          'DELETE FROM $t WHERE cauHoiId IN (SELECT id FROM CauHoi '
          'WHERE baiHocId = ? AND thuTu >= ? '
          'AND id NOT IN (SELECT cauHoiId FROM LichSuTraLoi))',
          [baiHocId, lesson.questions.length],
        );
      }
      await txn.rawDelete(
        'DELETE FROM CauHoi WHERE baiHocId = ? AND thuTu >= ? '
        'AND id NOT IN (SELECT cauHoiId FROM LichSuTraLoi)',
        [baiHocId, lesson.questions.length],
      );
    });
  }

  // ------------------------------------------------------------ quản lý tài khoản

  /// Email đăng ký của một tài khoản cục bộ (null nếu không có).
  Future<String?> emailOf(int userId) async {
    final d = await database;
    final r = await d.query('NguoiDung',
        columns: ['email'], where: 'id = ?', whereArgs: [userId], limit: 1);
    return r.isEmpty ? null : r.first['email'] as String?;
  }

  /// Kiểm tra mật khẩu của tài khoản cục bộ (dùng cho đổi mật khẩu / xóa tài khoản).
  Future<bool> verifyPassword(int userId, String password) async {
    final d = await database;
    final r = await d.query('NguoiDung',
        where: 'id = ?', whereArgs: [userId], limit: 1);
    if (r.isEmpty) return false;
    final u = NguoiDungModel.fromMap(r.first);
    return PasswordHasher.verify(password, u.matKhauHash, email: u.email);
  }

  /// Đổi mật khẩu cục bộ (băm lại bằng PBKDF2 + salt mới).
  Future<void> updatePassword(int userId, String newPassword) async {
    final d = await database;
    final hash = await PasswordHasher.hash(newPassword);
    await d.update('NguoiDung', {'matKhauHash': hash},
        where: 'id = ?', whereArgs: [userId]);
  }

  /// Xóa hẳn tài khoản cục bộ cùng toàn bộ dữ liệu học của tài khoản đó.
  Future<void> deleteAccount(int userId) async {
    final d = await database;
    await d.transaction((txn) async {
      for (final t in const [
        'KetQuaKiemTra',
        'LichSuLuyenNoi',
        'LichSuTraLoi',
        'LichSuBaiHoc',
        'SoTuVung',
        'NhacHoc',
        'HoSoHocTap',
      ]) {
        await txn.delete(t,
            where: 'nguoiDungId = ?', whereArgs: [userId]);
      }
      await txn.delete('NguoiDung', where: 'id = ?', whereArgs: [userId]);
    });
  }

  // ------------------------------------------------------------------- lịch sử

  Future<void> addLessonHistory({
    required int userId,
    required int baiHocId,
    required int seconds,
    required int xp,
    required int right,
    required int wrong,
    required bool perfect,
  }) async {
    if (userId == 0) return;
    try {
      final d = await database;
      await d.insert(
          'LichSuBaiHoc',
          LichSuBaiHocModel(
            nguoiDungId: userId,
            baiHocId: baiHocId,
            ngay: AppState.dayOf(DateTime.now()),
            thoiGianGiay: seconds,
            xpNhan: xp,
            soCauDung: right,
            soCauSai: wrong,
            hoanHao: perfect,
          ).toMap());
    } catch (e) {
      debugPrint('addLessonHistory lỗi: $e');
    }
  }

  Future<void> addAnswer({
    required int userId,
    required int cauHoiId,
    required QType type,
    required bool correct,
  }) async {
    if (userId == 0) return;
    try {
      final d = await database;
      await d.insert(
          'LichSuTraLoi',
          LichSuTraLoiModel(
            nguoiDungId: userId,
            cauHoiId: cauHoiId,
            kyNang: skillOf(type),
            dung: correct,
            thoiDiem: DateTime.now().millisecondsSinceEpoch,
          ).toMap());
    } catch (e) {
      debugPrint('addAnswer lỗi: $e');
    }
  }

  /// Lưu kết quả một lượt luyện nói (UC03). [score] là phần trăm từ nói đúng (0..100),
  /// [passed] là kết quả so với ngưỡng kPassPercent (core/constants.dart).
  Future<void> addSpeaking({
    required int userId,
    required String kind, // 'pronounce' | 'conversation'
    required String target,
    required String heard,
    required int score,
    required bool passed,
    required bool demo,
  }) async {
    if (userId == 0) return;
    try {
      final d = await database;
      final now = DateTime.now();
      await d.insert(
          'LichSuLuyenNoi',
          LichSuLuyenNoiModel(
            nguoiDungId: userId,
            loai: kind,
            cauMau: target,
            cauNhanDien: heard,
            diem: score,
            dat: passed,
            cheDoDemo: demo,
            thoiDiem: now.millisecondsSinceEpoch,
            ngay: AppState.dayOf(now),
          ).toMap());
    } catch (e) {
      debugPrint('addSpeaking lỗi: $e');
    }
  }

  /// Lưu kết quả một lần làm bài kiểm tra. [skills] là điểm từng kỹ năng (0..100).
  /// Lưu ý: câu hỏi của bài kiểm tra không nằm trong bảng CauHoi nên KHÔNG ghi vào
  /// LichSuTraLoi (khoá ngoại cauHoiId sẽ báo lỗi).
  Future<void> addTestResult({
    required int userId,
    required String kind, // 'final'
    required int right,
    required int total,
    required int seconds,
    required Map<String, int> skills,
  }) async {
    if (userId == 0) return;
    try {
      final d = await database;
      final now = DateTime.now();
      await d.insert(
          'KetQuaKiemTra',
          KetQuaKiemTraModel(
            nguoiDungId: userId,
            loai: kind,
            ngay: AppState.dayOf(now),
            thoiDiem: now.millisecondsSinceEpoch,
            soCauDung: right,
            tongSoCau: total,
            phanTram: total == 0 ? 0 : (right * 100 / total).round(),
            thoiGianGiay: seconds,
            chiTiet: jsonEncode(skills),
          ).toMap());
    } catch (e) {
      debugPrint('addTestResult lỗi: $e');
      // Cho màn hình Final Test biết việc lưu thất bại để hiển thị cảnh báo.
      rethrow;
    }
  }

  /// Các lần làm bài kiểm tra, mới nhất trước
  Future<List<KetQuaKiemTraModel>> testHistory(int userId,
      {String kind = 'final', int limit = 20}) async {
    final d = await database;
    final rows = await d.query('KetQuaKiemTra',
        where: 'nguoiDungId = ? AND loai = ?',
        whereArgs: [userId, kind],
        orderBy: 'thoiDiem DESC',
        limit: limit);
    return [for (final r in rows) KetQuaKiemTraModel.fromMap(r)];
  }

  /// Số liệu học tập của một ngày [day] (yyyy-MM-dd), dùng cho so sánh hôm nay / hôm qua.
  /// Luyện nói ở chế độ demo bị bỏ qua (giống biểu đồ Skill balance).
  Future<DayStats> dayStats(int userId, String day) async {
    final d = await database;
    final l = await d.rawQuery(
        'SELECT COUNT(*) AS bai, COALESCE(SUM(thoiGianGiay), 0) AS giay, '
        'COALESCE(SUM(xpNhan), 0) AS xp, COALESCE(SUM(soCauDung), 0) AS dung, '
        'COALESCE(SUM(soCauSai), 0) AS sai '
        'FROM LichSuBaiHoc WHERE nguoiDungId = ? AND ngay = ?',
        [userId, day]);
    final s = await d.rawQuery(
        'SELECT AVG(diem) AS tb, COUNT(*) AS n FROM LichSuLuyenNoi '
        'WHERE nguoiDungId = ? AND ngay = ? AND cheDoDemo = 0',
        [userId, day]);
    final t = await d.rawQuery(
        'SELECT AVG(phanTram) AS tb, COUNT(*) AS n FROM KetQuaKiemTra '
        'WHERE nguoiDungId = ? AND ngay = ? AND loai = ?',
        [userId, day, 'final']);
    int n(Object? v) => ((v as num?) ?? 0).toInt();
    final lr = l.first, sr = s.first, tr = t.first;
    return DayStats(
      lessons: n(lr['bai']),
      seconds: n(lr['giay']),
      xp: n(lr['xp']),
      right: n(lr['dung']),
      wrong: n(lr['sai']),
      speaking: n(sr['n']) > 0 ? ((sr['tb'] as num?) ?? 0).round() : null,
      finalTest: n(tr['n']) > 0 ? ((tr['tb'] as num?) ?? 0).round() : null,
    );
  }

  // ------------------------------------------------------------------ thống kê

  /// Số giây học theo từng ngày (yyyy-MM-dd) từ ngày [since] trở đi
  Future<Map<String, int>> secondsByDay(int userId, String since) async {
    final d = await database;
    final rows = await d.rawQuery(
        'SELECT ngay, SUM(thoiGianGiay) AS giay FROM LichSuBaiHoc '
        'WHERE nguoiDungId = ? AND ngay >= ? GROUP BY ngay',
        [userId, since]);
    return {
      for (final r in rows) r['ngay'] as String: ((r['giay'] as num?) ?? 0).toInt()
    };
  }

  /// Điểm theo kỹ năng (0..100). Kỹ năng chưa có dữ liệu thì không xuất hiện trong kết quả.
  /// Reading/Listening/Writing = % câu trả lời đúng; Speaking = điểm trung bình luyện nói
  /// (bỏ qua các lượt ở chế độ demo).
  Future<Map<String, int>> skillPercent(int userId) async {
    final d = await database;
    final out = <String, int>{};
    final rows = await d.rawQuery(
        'SELECT kyNang, SUM(dung) AS dung, COUNT(*) AS tong FROM LichSuTraLoi '
        'WHERE nguoiDungId = ? GROUP BY kyNang',
        [userId]);
    for (final r in rows) {
      final tong = ((r['tong'] as num?) ?? 0).toInt();
      final dung = ((r['dung'] as num?) ?? 0).toInt();
      if (tong > 0) out[r['kyNang'] as String] = (dung * 100 / tong).round();
    }
    final sp = await d.rawQuery(
        'SELECT AVG(diem) AS tb, COUNT(*) AS tong FROM LichSuLuyenNoi '
        'WHERE nguoiDungId = ? AND cheDoDemo = 0',
        [userId]);
    if (sp.isNotEmpty && ((sp.first['tong'] as num?) ?? 0) > 0) {
      out['Speaking'] = ((sp.first['tb'] as num?) ?? 0).round();
    }
    return out;
  }

  // ------------------------------------------------ khôi phục đa thiết bị Cloud

  /// Tạo mới hoặc cập nhật tài khoản cục bộ từ [CloudAccountSnapshot] (đăng nhập đa thiết bị),
  /// đồng thời khôi phục toàn bộ hồ sơ, từ vựng và lịch sử (chống trùng lặp khi gọi lại nhiều lần).
  Future<AppState> upsertCloudUserAndRestore({
    required String email,
    required String password,
    required CloudAccountSnapshot snapshot,
  }) async {
    final d = await database;
    return upsertCloudUserAndRestoreOnDb(
      d,
      email: email,
      password: password,
      snapshot: snapshot,
    );
  }

  /// Phiên bản nhận trực tiếp [Database] (phục vụ cả runtime lẫn unit test cách ly).
  Future<AppState> upsertCloudUserAndRestoreOnDb(
    Database d, {
    required String email,
    required String password,
    required CloudAccountSnapshot snapshot,
  }) async {
    final mail = normalizeEmail(email);
    final hash = await PasswordHasher.hash(password);
    final src = snapshot.state;

    return d.transaction((txn) async {
      final rows = await txn.query(
        'NguoiDung',
        where: 'email = ?',
        whereArgs: [mail],
        limit: 1,
      );

      int userId;
      if (rows.isEmpty) {
        await txn.update('NguoiDung', {'dangDangNhap': 0});
        userId = await txn.insert(
          'NguoiDung',
          NguoiDungModel(
            ten: src.name,
            email: mail,
            matKhauHash: hash,
            ngayTao: AppState.dayOf(DateTime.now()),
            dangDangNhap: true,
          ).toMap(),
        );
      } else {
        userId = rows.first['id'] as int;
        await txn.update('NguoiDung', {'dangDangNhap': 0});
        await txn.update(
          'NguoiDung',
          {
            'ten': src.name,
            'matKhauHash': hash,
            'dangDangNhap': 1,
          },
          where: 'id = ?',
          whereArgs: [userId],
        );
      }

      final restored = AppState(
        userId: userId,
        name: src.name,
        prefs: src.prefs,
        xp: src.xp,
        hearts: src.hearts,
        thoiGianHoiTim: src.thoiGianHoiTim,
        streak: src.streak,
        done: src.done,
        lastStudy: src.lastStudy,
        loggedIn: true,
        cards: src.cards,
        dayKey: src.dayKey,
        dLessons: src.dLessons,
        dXp: src.dXp,
        dReviews: src.dReviews,
        lessonsDone: src.lessonsDone,
        perfectLessons: src.perfectLessons,
        doneByGoal: Map<String, int>.of(src.doneByGoal),
        reminderOn: src.reminderOn,
        reminderHour: src.reminderHour,
        reminderMinute: src.reminderMinute,
      );

      await _writeState(txn, restored);
      await _restoreHistoryInTxn(txn, userId, snapshot);
      return restored;
    });
  }

  /// Chỉ bổ sung các bản ghi lịch sử còn thiếu từ Cloud vào SQLite (chống trùng lặp).
  Future<void> restoreCloudHistoryOnly(
    int userId,
    CloudAccountSnapshot snapshot,
  ) async {
    if (userId == 0) return;
    try {
      final d = await database;
      await d.transaction((txn) => _restoreHistoryInTxn(txn, userId, snapshot));
    } catch (e) {
      debugPrint('restoreCloudHistoryOnly lỗi: $e');
    }
  }

  Future<void> _restoreHistoryInTxn(
    DatabaseExecutor txn,
    int userId,
    CloudAccountSnapshot snapshot,
  ) async {
    // 1. Khôi phục LichSuBaiHoc (kiểm tra tồn tại BaiHoc để không vi phạm khóa ngoại, chống trùng)
    final lessonIdRows = await txn.query('BaiHoc', columns: ['id']);
    final validLessonIds = {
      for (final r in lessonIdRows) (r['id'] as num).toInt()
    };
    for (final item in snapshot.lessonHistory) {
      if (!validLessonIds.contains(item.baiHocId)) continue;
      final dup = await txn.query(
        'LichSuBaiHoc',
        columns: ['id'],
        where: 'nguoiDungId = ? AND baiHocId = ? AND ngay = ? AND '
            'thoiGianGiay = ? AND xpNhan = ? AND soCauDung = ? AND soCauSai = ?',
        whereArgs: [
          userId,
          item.baiHocId,
          item.ngay,
          item.thoiGianGiay,
          item.xpNhan,
          item.soCauDung,
          item.soCauSai,
        ],
        limit: 1,
      );
      if (dup.isEmpty) {
        await txn.insert(
          'LichSuBaiHoc',
          LichSuBaiHocModel(
            nguoiDungId: userId,
            baiHocId: item.baiHocId,
            ngay: item.ngay,
            thoiGianGiay: item.thoiGianGiay,
            xpNhan: item.xpNhan,
            soCauDung: item.soCauDung,
            soCauSai: item.soCauSai,
            hoanHao: item.hoanHao,
          ).toMap(),
        );
      }
    }

    // 2. Khôi phục KetQuaKiemTra (chống trùng theo thoiDiem hoặc bộ thông số)
    for (final item in snapshot.testResults) {
      final dup = item.thoiDiem > 0
          ? await txn.query(
              'KetQuaKiemTra',
              columns: ['id'],
              where: 'nguoiDungId = ? AND loai = ? AND thoiDiem = ?',
              whereArgs: [userId, item.loai, item.thoiDiem],
              limit: 1,
            )
          : await txn.query(
              'KetQuaKiemTra',
              columns: ['id'],
              where: 'nguoiDungId = ? AND loai = ? AND ngay = ? AND '
                  'soCauDung = ? AND tongSoCau = ? AND thoiGianGiay = ?',
              whereArgs: [
                userId,
                item.loai,
                item.ngay,
                item.soCauDung,
                item.tongSoCau,
                item.thoiGianGiay,
              ],
              limit: 1,
            );
      if (dup.isEmpty) {
        await txn.insert(
          'KetQuaKiemTra',
          KetQuaKiemTraModel(
            nguoiDungId: userId,
            loai: item.loai,
            ngay: item.ngay,
            thoiDiem: item.thoiDiem,
            soCauDung: item.soCauDung,
            tongSoCau: item.tongSoCau,
            phanTram: item.phanTram,
            thoiGianGiay: item.thoiGianGiay,
            chiTiet: jsonEncode(item.kyNang),
          ).toMap(),
        );
      }
    }

    // 3. Khôi phục LichSuLuyenNoi (chống trùng theo thoiDiem + cauMau hoặc bộ thông số)
    for (final item in snapshot.speakingHistory) {
      final dup = item.thoiDiem > 0
          ? await txn.query(
              'LichSuLuyenNoi',
              columns: ['id'],
              where: 'nguoiDungId = ? AND loai = ? AND thoiDiem = ? AND cauMau = ?',
              whereArgs: [userId, item.loai, item.thoiDiem, item.cauMau],
              limit: 1,
            )
          : await txn.query(
              'LichSuLuyenNoi',
              columns: ['id'],
              where: 'nguoiDungId = ? AND loai = ? AND ngay = ? AND '
                  'cauMau = ? AND diem = ?',
              whereArgs: [userId, item.loai, item.ngay, item.cauMau, item.diem],
              limit: 1,
            );
      if (dup.isEmpty) {
        await txn.insert(
          'LichSuLuyenNoi',
          LichSuLuyenNoiModel(
            nguoiDungId: userId,
            loai: item.loai,
            cauMau: item.cauMau,
            cauNhanDien: item.cauNhanDien,
            diem: item.diem,
            dat: item.dat,
            cheDoDemo: item.cheDoDemo,
            thoiDiem: item.thoiDiem,
            ngay: item.ngay,
          ).toMap(),
        );
      }
    }
  }
}
