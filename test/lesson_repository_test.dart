import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:ungdunghoctienganh/data/course_sync_service.dart';
import 'package:ungdunghoctienganh/data/lesson_repository.dart';
import 'package:ungdunghoctienganh/data/lesson_seed.dart';
import 'package:ungdunghoctienganh/database/database_helper.dart';
import 'package:ungdunghoctienganh/models/lesson.dart';
import 'package:ungdunghoctienganh/models/question.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<Database> openDb() async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    await db.execute('PRAGMA foreign_keys = ON');
    await DatabaseHelper.instance.createSchemaOnlyForTest(db);
    await DatabaseHelper.instance.seedMissingLessonsOnDb(db);
    DatabaseHelper.instance.useDatabaseForTest(db);
    return db;
  }

  group('Question JSON', () {
    test('toJson -> fromJson giữ nguyên mọi câu hỏi gốc', () {
      for (final lesson in seedLessons) {
        for (final q in lesson.questions) {
          final back = Question.fromJson(q.toJson());
          expect(back.type, q.type);
          expect(back.prompt, q.prompt);
          expect(back.options, q.options);
          expect(back.answer, q.answer);
          expect(back.pairs, q.pairs);
          expect(back.words, q.words);
          expect(back.sentence, q.sentence);
          expect(back.save, q.save);
        }
      }
    });
  });

  group('LessonRepository (SQLite)', () {
    setUp(() => LessonRepository.instance.resetForTest());

    test('đọc từ SQLite ra đúng nội dung bài học gốc', () async {
      await openDb();
      final loaded = await LessonRepository.instance.load();
      expect(loaded.length, seedLessons.length);
      for (var i = 0; i < seedLessons.length; i++) {
        expect(loaded[i].title, seedLessons[i].title);
        expect(loaded[i].questions.length, seedLessons[i].questions.length);
        for (var j = 0; j < seedLessons[i].questions.length; j++) {
          final a = loaded[i].questions[j], b = seedLessons[i].questions[j];
          expect(a.type, b.type, reason: 'bài ${i + 1} câu ${j + 1}');
          expect(a.prompt, b.prompt);
          expect(a.options, b.options);
          expect(a.correctText, b.correctText);
          expect(a.pairs, b.pairs);
          expect(a.save, b.save, reason: 'từ lưu vào sổ phải được giữ nguyên');
        }
      }
      expect(LessonRepository.instance.isLoaded, isTrue);
    });

    test('upsertLesson cập nhật bài đã có và thêm bài mới', () async {
      await openDb();
      final lesson = Lesson('Bài đã sửa', [
        const Question.choice('Chọn từ đúng', ['a', 'b'], 'a'),
      ]);
      await DatabaseHelper.instance.upsertLesson(1, 0, lesson, 5);
      await DatabaseHelper.instance.upsertLesson(
          99,
          98,
          Lesson('Bài mới', [const Question.listenType('Nghe và gõ', 'hello')]),
          1);

      final versions = await DatabaseHelper.instance.lessonVersions();
      expect(versions[1], 5);
      expect(versions[99], 1);

      final loaded = await LessonRepository.instance.load();
      expect(loaded.first.title, 'Bài đã sửa');
      expect(loaded.first.questions.length, 1);
      expect(loaded.last.title, 'Bài mới');
      expect(loaded.length, seedLessons.length + 1);
    });

    test('lessonFromDoc dựng bài học từ document Firestore', () {
      final lesson = CourseSyncService.lessonFromDoc({
        'title': 'Greetings',
        'questions': [
          const Question.choice('Hello nghĩa là gì?', ['xin chào', 'tạm biệt'],
                  'xin chào')
              .toJson(),
        ],
      });
      expect(lesson.title, 'Greetings');
      expect(lesson.questions.single.answer, 'xin chào');
    });
  });
}
