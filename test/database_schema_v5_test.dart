import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ungdunghoctienganh/database/database_helper.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('SQLite Schema v5 — toàn vẹn 14 bảng và seed 45 bài học', () {
    test('Khởi tạo đủ chính xác 14 bảng nghiệp vụ và các cột nâng cấp v4/v5', () async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(() => db.close());

      await db.execute('PRAGMA foreign_keys = ON');
      await DatabaseHelper.instance.createSchemaOnlyForTest(db);

      final tableRows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
      );
      final tableNames = tableRows.map((r) => r['name'] as String).toSet();

      const expectedTables = {
        'NguoiDung',
        'HoSoHocTap',
        'NhacHoc',
        'BaiHoc',
        'CauHoi',
        'LuaChon',
        'CapGhepTu',
        'TuSapXep',
        'TuVung',
        'SoTuVung',
        'LichSuBaiHoc',
        'LichSuTraLoi',
        'LichSuLuyenNoi',
        'KetQuaKiemTra',
      };

      expect(tableNames, equals(expectedTables));

      // Kiểm tra các cột quan trọng của v4 và v5
      Future<Set<String>> colsOf(String table) async {
        final info = await db.rawQuery('PRAGMA table_info($table)');
        return info.map((r) => r['name'] as String).toSet();
      }

      expect(await colsOf('HoSoHocTap'), contains('tienDoMucTieu'));
      expect(await colsOf('BaiHoc'), contains('phienBan'));
      expect(await colsOf('CauHoi'), contains('tuLuuJson'));
      expect(await colsOf('SoTuVung'), contains('capNhatMs'));
    });

    test('seedMissingLessonsOnDb nạp đủ 45 bài / 360 câu và chống trùng khi chạy 2 lần', () async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(() => db.close());

      await db.execute('PRAGMA foreign_keys = ON');
      await DatabaseHelper.instance.createSchemaOnlyForTest(db);

      await DatabaseHelper.instance.seedMissingLessonsOnDb(db);
      await DatabaseHelper.instance.seedMissingLessonsOnDb(db);

      final lessons = await db.query('BaiHoc');
      final questions = await db.query('CauHoi');

      expect(lessons.length, 45);
      expect(questions.length, 360);
    });
  });
}
