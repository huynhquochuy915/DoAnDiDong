// Xuất toàn bộ bài học gốc ra tool/lessons.json để nạp lên Firestore.
// Chạy:  dart run tool/export_lessons.dart
// (nếu báo lỗi dart:ui, chạy bằng:  flutter test tool/export_lessons.dart  hoặc bỏ qua bước này)
import 'dart:convert';
import 'dart:io';

import 'package:ungdunghoctienganh/data/lesson_seed.dart';

void main() {
  final out = [
    for (var i = 0; i < seedLessons.length; i++)
      {
        'id': i + 1,
        'order': i,
        'version': 1,
        'title': seedLessons[i].title,
        'questions': [for (final q in seedLessons[i].questions) q.toJson()],
      }
  ];
  File('tool/lessons.json')
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(out));
  stdout.writeln('Đã xuất ${out.length} bài ra tool/lessons.json');
}
