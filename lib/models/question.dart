/// Năm dạng bài tập trong một bài học
enum QType { choice, match, listenType, order, fill }

/// Mỗi bài tập báo cho màn hình bài học biết: đã trả lời xong chưa, và đúng hay sai
typedef AnswerChanged = void Function(bool ready, bool correct);

class Question {
  final QType type;
  final String prompt;
  final List<String> options; // trắc nghiệm, điền chỗ trống
  final String answer; // đáp án đúng (trắc nghiệm, nghe - viết, điền chỗ trống)
  final String? say; // câu cần phát âm (nếu có)
  final List<List<String>> pairs; // ghép từ: [tiếng Anh, tiếng Việt]
  final List<String> words; // sắp xếp câu: các từ theo thứ tự đúng
  final String sentence; // sắp xếp câu: nghĩa tiếng Việt; điền chỗ trống: câu có ___
  final List<List<String>> save; // từ đưa vào sổ khi làm sai: [en, vi, ipa, ví dụ]

  const Question.choice(this.prompt, this.options, this.answer,
      {this.say, this.save = const []})
      : type = QType.choice,
        pairs = const [],
        words = const [],
        sentence = '';

  const Question.match(this.prompt, this.pairs)
      : type = QType.match,
        options = const [],
        answer = '',
        say = null,
        words = const [],
        sentence = '',
        save = const [];

  const Question.listenType(this.prompt, this.answer, {this.save = const []})
      : type = QType.listenType,
        options = const [],
        pairs = const [],
        say = answer,
        words = const [],
        sentence = '';

  const Question.order(this.prompt, this.sentence, this.words,
      {this.save = const []})
      : type = QType.order,
        options = const [],
        answer = '',
        say = null,
        pairs = const [];

  const Question.fill(this.prompt, this.sentence, this.options, this.answer,
      {this.save = const []})
      : type = QType.fill,
        say = null,
        pairs = const [],
        words = const [];

  /// Đáp án hiển thị khi trả lời sai
  String get correctText => type == QType.order ? words.join(' ') : answer;

  /// Các từ sẽ được thêm vào sổ từ vựng khi người học làm sai câu này
  List<List<String>> get reviewWords => type == QType.match
      ? [for (final p in pairs) [p[0], p[1], '', '']]
      : save;

  /// Chuyển sang JSON (dùng để xuất bài học lên Firestore `courses`).
  Map<String, dynamic> toJson() => {
        'type': type.name,
        'prompt': prompt,
        'options': options,
        'answer': answer,
        'say': say,
        'pairs': pairs,
        'words': words,
        'sentence': sentence,
        'save': save,
      };

  /// Dựng lại câu hỏi từ JSON (Firestore). Dữ liệu thiếu trường thì dùng giá trị rỗng.
  factory Question.fromJson(Map<String, dynamic> j) {
    List<String> strs(String k) =>
        [for (final e in (j[k] as List? ?? const [])) e.toString()];
    List<List<String>> lists(String k) => [
          for (final e in (j[k] as List? ?? const []))
            [for (final x in (e as List)) x.toString()]
        ];
    final prompt = (j['prompt'] as String?) ?? '';
    final answer = (j['answer'] as String?) ?? '';
    final sentence = (j['sentence'] as String?) ?? '';
    switch (j['type']) {
      case 'choice':
        return Question.choice(prompt, strs('options'), answer,
            say: j['say'] as String?, save: lists('save'));
      case 'match':
        return Question.match(prompt, lists('pairs'));
      case 'listenType':
        return Question.listenType(prompt, answer, save: lists('save'));
      case 'order':
        return Question.order(prompt, sentence, strs('words'),
            save: lists('save'));
      default:
        return Question.fill(prompt, sentence, strs('options'), answer,
            save: lists('save'));
    }
  }
}
