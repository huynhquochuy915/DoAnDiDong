/// Bài kiểm tra đầu vào: xếp trình độ A1 hay A2 khi mở app lần đầu.
///
/// File này thuần Dart (không import Flutter) nên có thể test trực tiếp.
///  - 6 câu mức A1 rồi 6 câu mức A2, tất cả là trắc nghiệm 3 lựa chọn.
///  - Học viên có thể bấm "Tôi không biết" để khỏi đoán mò (tính là sai).
///  - Thích ứng: nếu làm đúng không quá [kStopAfterA1Max] câu A1 thì dừng sớm,
///    không bắt làm tiếp phần A2.
library;

/// Kỹ năng của câu hỏi (hiện trên màn hình làm bài)
enum PlacementSkill { grammar, vocab, reading, listening }

String placementSkillVi(PlacementSkill s) {
  switch (s) {
    case PlacementSkill.grammar:
      return 'Ngữ pháp';
    case PlacementSkill.vocab:
      return 'Từ vựng';
    case PlacementSkill.reading:
      return 'Đọc hiểu';
    case PlacementSkill.listening:
      return 'Nghe';
  }
}

class PlacementQuestion {
  final String level; // 'A1' | 'A2'
  final PlacementSkill skill;
  final String prompt; // câu hỏi (có thể kèm đoạn văn)
  final List<String> options;
  final int answerIndex; // vị trí đáp án đúng trong [options]
  final String? say; // nếu có: câu sẽ được đọc to bằng TTS (câu hỏi nghe)

  const PlacementQuestion(
    this.level,
    this.skill,
    this.prompt,
    this.options,
    this.answerIndex, {
    this.say,
  });
}

/// Số câu mỗi mức. Phần A1 luôn đứng trước phần A2 trong [kPlacementQuestions].
const kQuestionsPerLevel = 6;

/// Làm đúng không quá chừng này câu A1 thì kết thúc sớm (xếp A1 mức đầu).
const kStopAfterA1Max = 2;

/// Ngưỡng xếp A2: đúng ít nhất [kA2NeedA1] câu A1 và [kA2NeedA2] câu A2.
const kA2NeedA1 = 5;
const kA2NeedA2 = 4;

/// A1 vững (đúng ít nhất chừng này câu A1) thì bỏ qua các bài chào hỏi, số, màu.
const kA1SolidNeed = 5;

/// Bài bắt đầu (chỉ số trong lộ trình) theo từng kết quả.
/// Khớp các mốc "Jump ahead" ở HomeScreen: 4 = Family, 8 = Daily Routine.
const kStartA1 = 0;
const kStartA1Solid = 4;
const kStartA2 = 8;

const kPlacementQuestions = <PlacementQuestion>[
  // ---------------------------------------------------------------- A1
  PlacementQuestion(
    'A1',
    PlacementSkill.grammar,
    'Chọn đáp án đúng:\n"My name ___ Lan."',
    ['am', 'is', 'are'],
    1,
  ),
  PlacementQuestion(
    'A1',
    PlacementSkill.vocab,
    'Từ nào có nghĩa là "bốn" (số 4)?',
    ['four', 'five', 'fourteen'],
    0,
  ),
  PlacementQuestion(
    'A1',
    PlacementSkill.grammar,
    'Chọn đáp án đúng:\n"They ___ students."',
    ['is', 'are', 'am'],
    1,
  ),
  PlacementQuestion(
    'A1',
    PlacementSkill.reading,
    'A: How are you?\nB: ___',
    ["I'm fine, thanks.", 'It is Monday.', 'My name is Tom.'],
    0,
  ),
  PlacementQuestion(
    'A1',
    PlacementSkill.grammar,
    'Chọn đáp án đúng:\n"There ___ three books on the table."',
    ['is', 'am', 'are'],
    2,
  ),
  PlacementQuestion(
    'A1',
    PlacementSkill.listening,
    'Bấm nút loa, nghe rồi chọn nghĩa đúng.',
    ['Chào buổi sáng', 'Chúc ngủ ngon', 'Tạm biệt'],
    0,
    say: 'Good morning',
  ),
  // ---------------------------------------------------------------- A2
  PlacementQuestion(
    'A2',
    PlacementSkill.grammar,
    'Chọn đáp án đúng:\n"Yesterday I ___ to the market."',
    ['go', 'went', 'going'],
    1,
  ),
  PlacementQuestion(
    'A2',
    PlacementSkill.grammar,
    'Chọn đáp án đúng:\n"This bag is ___ than that one."',
    ['cheap', 'more cheap', 'cheaper'],
    2,
  ),
  PlacementQuestion(
    'A2',
    PlacementSkill.reading,
    'Chọn câu trả lời phù hợp nhất:\n"Would you like some tea?"',
    ['Yes, please.', 'Yes, I am.', "It's tea."],
    0,
  ),
  PlacementQuestion(
    'A2',
    PlacementSkill.grammar,
    'Chọn đáp án đúng:\n"We ___ visit Da Nang next week."',
    ['are going to', 'went to', 'are go to'],
    0,
  ),
  PlacementQuestion(
    'A2',
    PlacementSkill.reading,
    'Đọc đoạn văn:\n"Tom gets up at 7. He has breakfast at 7:30 and goes to '
        'work by bus. He finishes work at 5 p.m."\n\nTom đi làm bằng gì?',
    ['By bus', 'By car', 'On foot'],
    0,
  ),
  PlacementQuestion(
    'A2',
    PlacementSkill.listening,
    'Bấm nút loa: cuộc họp bắt đầu lúc mấy giờ?',
    ['9:15', '9:30', '10:30'],
    1,
    say: 'The meeting starts at half past nine.',
  ),
];

/// Kết quả một lần làm bài kiểm tra đầu vào.
class PlacementResult {
  /// 'A1' hoặc 'A2'
  final String level;

  /// Bài bắt đầu được đề xuất (chỉ số trong lộ trình, 0 = bài đầu tiên)
  final int startLesson;

  /// Số câu đúng ở phần A1 và phần A2, số câu đã hiển thị ở mỗi phần
  final int a1Correct, a1Total, a2Correct, a2Total;

  const PlacementResult({
    required this.level,
    required this.startLesson,
    required this.a1Correct,
    required this.a1Total,
    required this.a2Correct,
    required this.a2Total,
  });

  int get correct => a1Correct + a2Correct;
  int get total => a1Total + a2Total;

  /// Tên cấp độ lưu trong Prefs.level (khớp ProfileScreen._levelVi)
  String get prefsLevel => level == 'A2' ? 'Elementary' : 'Beginner';

  /// Nhãn hiển thị cho học viên
  String get label {
    if (level == 'A2') return 'A2 · Sơ cấp';
    return startLesson >= kStartA1Solid
        ? 'A1 · Cơ bản vững'
        : 'A1 · Mới bắt đầu';
  }

  /// Dùng lại kết quả nhưng học từ một bài khác (ví dụ "Học từ đầu").
  PlacementResult withStart(int lesson) => PlacementResult(
        level: level,
        startLesson: lesson,
        a1Correct: a1Correct,
        a1Total: a1Total,
        a2Correct: a2Correct,
        a2Total: a2Total,
      );
}

/// Có nên dừng bài kiểm tra ngay sau câu vừa trả lời không?
/// [correctFlags]: kết quả từng câu đã trả lời (true = đúng), theo thứ tự câu hỏi.
bool placementShouldStop(List<bool> correctFlags) {
  if (correctFlags.length >= kPlacementQuestions.length) return true;
  if (correctFlags.length == kQuestionsPerLevel) {
    final a1 = correctFlags.where((c) => c).length;
    return a1 <= kStopAfterA1Max;
  }
  return false;
}

/// Chấm điểm. [correctFlags]: kết quả từng câu đã trả lời, theo thứ tự câu hỏi
/// (có thể ngắn hơn bộ đề nếu dừng sớm).
PlacementResult gradePlacement(List<bool> correctFlags) {
  final a1Flags = correctFlags.take(kQuestionsPerLevel).toList();
  final a2Flags = correctFlags.length > kQuestionsPerLevel
      ? correctFlags.sublist(kQuestionsPerLevel)
      : <bool>[];
  final a1 = a1Flags.where((c) => c).length;
  final a2 = a2Flags.where((c) => c).length;

  final isA2 = a1 >= kA2NeedA1 && a2 >= kA2NeedA2;
  final String level;
  final int start;
  if (isA2) {
    level = 'A2';
    start = kStartA2;
  } else {
    level = 'A1';
    start = a1 >= kA1SolidNeed ? kStartA1Solid : kStartA1;
  }
  return PlacementResult(
    level: level,
    startLesson: start,
    a1Correct: a1,
    a1Total: a1Flags.length,
    a2Correct: a2,
    a2Total: a2Flags.length,
  );
}
