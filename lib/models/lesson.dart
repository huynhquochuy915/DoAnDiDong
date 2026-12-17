import 'question.dart';

/// Một bài học trên lộ trình: tên + danh sách câu hỏi
class Lesson {
  final String title;
  final List<Question> questions;
  const Lesson(this.title, this.questions);
}
