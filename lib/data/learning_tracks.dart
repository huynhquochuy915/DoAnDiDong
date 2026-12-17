import 'dart:math' as math;

import '../models/app_state.dart';
import '../models/lesson.dart';
import 'lesson_data.dart';

/// Lộ trình học theo mục tiêu. Kho bài (`lessons`) dùng chung; mỗi lộ trình chỉ là
/// danh sách chỉ số bài trong kho theo đúng thứ tự học, nên id bài trong SQLite,
/// Firestore và `xp_claims` không đổi.
///
/// Mọi lộ trình dài 25 bài = 5 phần × 5 bài:
///  - Phần 1-2 (10 bài): dùng chung, khớp bài kiểm tra đầu vào.
///  - Phần 3-4 (10 bài): riêng cho từng mục tiêu.
///  - Phần 5 (5 bài): mở rộng, dùng chung, để không bài nào trong kho bị bỏ phí.
class LearningTrack {
  final String goal; // khớp Prefs.goal: 'Travel' | 'Career' | 'School'
  final List<int> path; // chỉ số bài trong kho, theo thứ tự học
  final List<String> sectionNames; // tên từng phần (5 bài / phần)
  const LearningTrack(this.goal, this.path, this.sectionNames);
}

/// Chỉ số bài trong kho: 0-9 nền tảng, 10-29 bài gốc còn lại, 30-34 Du lịch,
/// 35-39 Công việc, 40-44 Học tập.
const _core = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];

/// Health & Emotions, Cooking, Holidays, Sports, Nature
const _extension = [15, 21, 22, 24, 28];

const _coreSections = ['Làm quen & Gia đình', 'Ăn uống & Nhịp sống hằng ngày'];
const _extensionSection = 'Mở rộng: Sức khỏe & Cuộc sống';

const learningTracks = <LearningTrack>[
  LearningTrack(
    'Travel',
    // Giữ nguyên thứ tự cũ tới bài 14 để người đã học không bị lệch tiến độ
    [..._core, 10, 11, 12, 13, 18, 30, 31, 32, 33, 34, ..._extension],
    [
      ..._coreSections,
      'Thời tiết, Mua sắm & Di chuyển',
      'Lưu trú, Ăn uống & Khẩn cấp',
      _extensionSection,
    ],
  ),
  LearningTrack(
    'Career',
    [..._core, 14, 27, 35, 36, 20, 23, 26, 37, 38, 39, ..._extension],
    [
      ..._coreSections,
      'Môi trường văn phòng',
      'Phỏng vấn & Thuyết trình',
      _extensionSection,
    ],
  ),
  LearningTrack(
    'School',
    [..._core, 17, 40, 41, 42, 19, 16, 25, 43, 44, 29, ..._extension],
    [
      ..._coreSections,
      'Lớp học & Thi cử',
      'Viết bài & Làm việc nhóm',
      _extensionSection,
    ],
  ),
];

/// Lộ trình của một mục tiêu (mục tiêu lạ thì dùng Du lịch).
LearningTrack trackFor(String goal) => learningTracks
    .firstWhere((t) => t.goal == goal, orElse: () => learningTracks.first);

/// Chỉ số bài trong kho theo thứ tự học. Bỏ chỉ số vượt kho (phòng khi SQLite
/// chưa có đủ bài) nên danh sách luôn dùng được.
List<int> trackPath(String goal) =>
    [for (final i in trackFor(goal).path) if (i < lessons.length) i];

int trackLength(String goal) => trackPath(goal).length;

/// Các bài của lộ trình, theo thứ tự học.
List<Lesson> trackLessons(String goal) =>
    [for (final i in trackPath(goal)) lessons[i]];

/// Bài thứ [position] (từ 0) của lộ trình nằm ở đâu trong kho bài.
int masterIndex(String goal, int position) => trackPath(goal)[position];

/// Khi đổi mục tiêu: các bài đã học ở lộ trình cũ và cũng nằm đầu lộ trình mới
/// (phần dùng chung) được tính là đã học.
int creditedDone(String oldGoal, int oldDone, String newGoal) {
  final finished = trackPath(oldGoal).take(oldDone).toSet();
  var n = 0;
  for (final i in trackPath(newGoal)) {
    if (!finished.contains(i)) break;
    n++;
  }
  return n;
}

/// Đổi mục tiêu cho [s]: lưu tiến độ lộ trình cũ vào `doneByGoal`, nạp tiến độ
/// lộ trình mới (lấy số lớn hơn giữa tiến độ đã lưu và phần dùng chung được tính).
void switchGoal(AppState s, String newGoal) {
  final old = s.prefs.goal;
  if (old == newGoal) return;
  final credited = creditedDone(old, s.done, newGoal);
  s.doneByGoal[old] = s.done;
  final saved = s.doneByGoal.remove(newGoal) ?? 0;
  s.done = math.min(math.max(saved, credited), trackLength(newGoal));
  s.prefs = s.prefs.copyWith(goal: newGoal);
}

/// Dữ liệu cũ (trước khi có lộ trình) lưu `done` = số bài đã học theo thứ tự kho:
/// bài 0..done-1. Quy đổi sang số bài đã học liên tiếp từ đầu lộ trình mới.
int migrateLegacyDone(String goal, int legacyDone) {
  var n = 0;
  for (final i in trackFor(goal).path) {
    if (i >= legacyDone) break;
    n++;
  }
  return n;
}

/// Tiến độ đọc từ tài liệu người dùng trên Firestore.
class CloudProgress {
  final int done; // số bài đã xong của mục tiêu đang chọn
  final Map<String, int> byGoal; // tiến độ theo từng mục tiêu (đã gồm mục tiêu đang chọn)
  const CloudProgress(this.done, this.byGoal);
}

/// Bản cũ chưa có `doneByGoal`: `done` theo thứ tự cũ nên phải quy đổi.
CloudProgress readCloudProgress(
    Map<String, dynamic> data, String goal, int fallbackDone) {
  final rawDone = (data['done'] as num?)?.toInt();
  final raw = data['doneByGoal'];
  if (raw is Map) {
    final byGoal = <String, int>{
      for (final e in raw.entries)
        if (e.value is num) e.key.toString(): (e.value as num).toInt(),
    };
    return CloudProgress(byGoal[goal] ?? rawDone ?? fallbackDone, byGoal);
  }
  if (rawDone == null) return CloudProgress(fallbackDone, <String, int>{});
  return CloudProgress(migrateLegacyDone(goal, rawDone), <String, int>{});
}
