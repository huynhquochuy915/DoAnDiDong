import '../models/lesson.dart';
import 'lesson_repository.dart';

export 'lesson_seed.dart';

/// Danh sách bài học đang dùng trong ứng dụng.
/// Đọc từ SQLite qua [LessonRepository] (đã gồm bài tải thêm từ Firestore `courses`);
/// trước khi đọc xong thì dùng dữ liệu gốc `seedLessons`.
List<Lesson> get lessons => LessonRepository.instance.lessons;
