import 'package:flutter/foundation.dart';

import '../core/logger.dart';
import '../database/database_helper.dart';
import '../firebase/firebase_service.dart';
import '../models/lesson.dart';
import '../models/question.dart';
import 'lesson_repository.dart';

/// Tải nội dung bài học mới/cập nhật từ Cloud Firestore (`courses/lesson_<id>`) về SQLite.
/// Nhờ vậy thêm bài chỉ cần nạp dữ liệu lên Firestore (script `tool/seed_courses.js`),
/// không phải sửa code hay phát hành lại ứng dụng. Mất mạng thì app vẫn học bằng dữ liệu đã lưu.
///
/// Mỗi document: { id, order, version, title, questions: [ Question.toJson() ... ] }.
/// Chỉ ghi khi `version` trên cloud lớn hơn phiên bản trong SQLite.
class CourseSyncService {
  CourseSyncService._();

  /// Trả về số bài đã cập nhật (0 nếu không có gì mới hoặc không có mạng).
  static Future<int> refresh() async {
    final fs = FirebaseService.instance;
    final db = fs.firestore;
    if (!fs.isReady || db == null || fs.currentUid == null) return 0;
    try {
      final snap = await db
          .collection('courses')
          .orderBy('order')
          .get()
          .timeout(const Duration(seconds: 10));
      final local = await DatabaseHelper.instance.lessonVersions();
      var updated = 0;
      for (final doc in snap.docs) {
        final data = doc.data();
        final id = (data['id'] as num?)?.toInt();
        final questions = data['questions'];
        if (id == null || questions is! List || questions.isEmpty) continue;
        final version = (data['version'] as num?)?.toInt() ?? 1;
        if ((local[id] ?? 0) >= version) continue;
        final lesson = Lesson((data['title'] as String?) ?? 'Bài $id', [
          for (final q in questions)
            Question.fromJson(Map<String, dynamic>.from(q as Map)),
        ]);
        await DatabaseHelper.instance.upsertLesson(
            id, (data['order'] as num?)?.toInt() ?? id - 1, lesson, version);
        updated++;
      }
      if (updated > 0) await LessonRepository.instance.load();
      return updated;
    } catch (e, st) {
      logError('CourseSyncService.refresh', e, st);
      return 0;
    }
  }

  @visibleForTesting
  static Lesson lessonFromDoc(Map<String, dynamic> data) =>
      Lesson((data['title'] as String?) ?? '', [
        for (final q in (data['questions'] as List? ?? const []))
          Question.fromJson(Map<String, dynamic>.from(q as Map)),
      ]);
}
