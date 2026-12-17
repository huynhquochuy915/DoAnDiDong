import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/logger.dart';
import '../database/database_helper.dart';
import '../models/lesson.dart';
import '../models/question.dart';
import 'lesson_seed.dart';

/// Nguồn bài học duy nhất của ứng dụng: đọc từ SQLite (5 bảng BaiHoc, CauHoi, LuaChon,
/// CapGhepTu, TuSapXep). Dữ liệu gốc `seedLessons` chỉ dùng để nạp lần đầu và làm dự phòng.
/// Bài mới tải từ Firestore (xem CourseSyncService) cũng được ghi vào SQLite rồi đọc lại ở đây.
class LessonRepository {
  LessonRepository._();
  static final LessonRepository instance = LessonRepository._();

  List<Lesson>? _cache;

  /// Tăng mỗi lần nội dung được nạp lại, để giao diện có thể lắng nghe và vẽ lại.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  bool get isLoaded => _cache != null;

  /// Danh sách bài học hiện tại (dữ liệu gốc nếu chưa đọc xong SQLite).
  List<Lesson> get lessons => _cache ?? seedLessons;

  /// Đọc toàn bộ bài học từ SQLite bằng 5 truy vấn (không bị N+1).
  Future<List<Lesson>> load() async {
    try {
      final d = await DatabaseHelper.instance.database;
      final bai = await d.query('BaiHoc', orderBy: 'thuTu');
      final cau = await d.query('CauHoi', orderBy: 'baiHocId, thuTu');
      final lc = await d.query('LuaChon', orderBy: 'cauHoiId, thuTu');
      final gt = await d.query('CapGhepTu', orderBy: 'cauHoiId, thuTu');
      final sx = await d.query('TuSapXep', orderBy: 'cauHoiId, thuTu');

      Map<int, List<Map<String, Object?>>> group(
          List<Map<String, Object?>> rows, String key) {
        final m = <int, List<Map<String, Object?>>>{};
        for (final r in rows) {
          (m[(r[key] as num).toInt()] ??= <Map<String, Object?>>[]).add(r);
        }
        return m;
      }

      final byLesson = group(cau, 'baiHocId');
      final opts = group(lc, 'cauHoiId');
      final pairs = group(gt, 'cauHoiId');
      final words = group(sx, 'cauHoiId');

      final result = <Lesson>[];
      for (final b in bai) {
        final qs = byLesson[(b['id'] as num).toInt()] ?? const [];
        if (qs.isEmpty) continue;
        result.add(Lesson(b['tieuDe'] as String, [
          for (final r in qs)
            toQuestion(
              r,
              [for (final o in opts[(r['id'] as num).toInt()] ?? const []) o['noiDung'] as String],
              [
                for (final p in pairs[(r['id'] as num).toInt()] ?? const [])
                  [p['en'] as String, p['vi'] as String]
              ],
              [for (final w in words[(r['id'] as num).toInt()] ?? const []) w['tu'] as String],
            ),
        ]));
      }
      if (result.isEmpty) return lessons; // DB trống: giữ dữ liệu gốc
      _cache = result;
      revision.value++;
      return result;
    } catch (e, st) {
      logError('LessonRepository.load', e, st);
      return lessons;
    }
  }

  /// Dựng một [Question] từ các dòng SQLite. Công khai để dễ kiểm thử.
  @visibleForTesting
  static Question toQuestion(Map<String, Object?> r, List<String> opts,
      List<List<String>> pairs, List<String> words) {
    final prompt = r['noiDung'] as String;
    final answer = (r['dapAn'] as String?) ?? '';
    final sentence = (r['cauViet'] as String?) ?? '';
    final save = <List<String>>[];
    try {
      for (final e in jsonDecode((r['tuLuuJson'] as String?) ?? '[]') as List) {
        save.add([for (final x in e as List) x.toString()]);
      }
    } catch (e, st) {
      logError('LessonRepository.toQuestion.save', e, st);
    }
    switch (r['loai']) {
      case 'choice':
        return Question.choice(prompt, opts, answer,
            say: r['cauPhatAm'] as String?, save: save);
      case 'match':
        return Question.match(prompt, pairs);
      case 'listenType':
        return Question.listenType(prompt, answer, save: save);
      case 'order':
        return Question.order(prompt, sentence, words, save: save);
      default:
        return Question.fill(prompt, sentence, opts, answer, save: save);
    }
  }

  /// Chỉ dùng trong test: đặt hoặc xóa bộ nhớ đệm.
  @visibleForTesting
  void resetForTest() {
    _cache = null;
  }
}
