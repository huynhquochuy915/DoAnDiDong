import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/feedback.dart';
import '../../core/theme.dart';
import '../../models/app_state.dart';
import '../../models/lesson.dart';
import '../../models/question.dart';
import '../../widgets/exercises/choice_exercise.dart';
import '../../widgets/exercises/fill_exercise.dart';
import '../../widgets/exercises/match_exercise.dart';
import '../../widgets/exercises/order_exercise.dart';
import '../../widgets/exercises/typing_exercise.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';
import '../../widgets/progress_bar.dart';

/// Kết quả một lần làm xong bài học
class LessonResult {
  final int gain, seconds, right, wrong;
  final bool perfect;
  const LessonResult({
    required this.gain,
    required this.perfect,
    required this.seconds,
    required this.right,
    required this.wrong,
  });
}

/// Màn hình làm bài: lần lượt qua các câu hỏi của một bài học.
/// Được mở bằng Navigator.push từ RootScreen.
class LessonScreen extends StatefulWidget {
  final Lesson lesson;
  final AppState state; // tim được đọc/ghi trực tiếp trên trạng thái này
  final VoidCallback onHeartsChanged, onExit;
  final void Function(List<List<String>> words) onMistake; // từ làm sai → sổ từ vựng
  final void Function(int questionIndex, Question q, bool correct) onAnswered;
  final void Function(LessonResult result) onComplete;
  const LessonScreen(
      {super.key,
      required this.lesson,
      required this.state,
      required this.onHeartsChanged,
      required this.onExit,
      required this.onMistake,
      required this.onAnswered,
      required this.onComplete});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  int i = 0, right = 0, mistakes = 0;
  bool ready = false, correct = false;
  String status = 'idle'; // idle | right | wrong
  final DateTime _startedAt = DateTime.now();

  int get hearts => widget.state.hearts;

  List<Question> get qs => widget.lesson.questions;

  void onAnswer(bool r, bool c) => setState(() {
        ready = r;
        correct = c;
      });

  void check() {
    final isRight = correct;
    if (isRight) {
      Fx.right(); // rung nhẹ + âm "đúng"
      setState(() {
        status = 'right';
        right++;
      });
    } else {
      Fx.wrong(); // rung HapticFeedback.vibrate() + âm "sai"
      setState(() {
        status = 'wrong';
        mistakes++;
        widget.state.loseHeart();
      });
      widget.onHeartsChanged();
      widget.onMistake(qs[i].reviewWords);
    }
    widget.onAnswered(i, qs[i], isRight);
  }

  void next() {
    if (i + 1 >= qs.length) {
      widget.onComplete(LessonResult(
        gain: 10 + right * 8,
        perfect: mistakes == 0,
        seconds: DateTime.now().difference(_startedAt).inSeconds,
        right: right,
        wrong: mistakes,
      ));
      return;
    }
    setState(() {
      i++;
      ready = false;
      correct = false;
      status = 'idle';
    });
  }

  Widget _exercise(Question q) {
    final locked = status != 'idle';
    switch (q.type) {
      case QType.choice:
        return ChoiceExercise(key: ValueKey(i), q: q, locked: locked, onChanged: onAnswer);
      case QType.match:
        return MatchExercise(key: ValueKey(i), q: q, locked: locked, onChanged: onAnswer);
      case QType.listenType:
        return TypingExercise(key: ValueKey(i), q: q, locked: locked, onChanged: onAnswer);
      case QType.order:
        return OrderExercise(key: ValueKey(i), q: q, locked: locked, onChanged: onAnswer);
      case QType.fill:
        return FillExercise(key: ValueKey(i), q: q, locked: locked, onChanged: onAnswer);
    }
  }

  String _hint(Question q) =>
      q.type == QType.match ? 'Xem lại các cặp từ và thử lại nhé.' : 'Đáp án đúng: ${q.correctText}';

  @override
  Widget build(BuildContext context) {
    final q = qs[i];
    final total = qs.length;

    if (hearts <= 0 && status == 'idle') {
      return _OutOfHearts(
        state: widget.state,
        onQuit: widget.onExit,
        onRegenerated: () {
          widget.onHeartsChanged();
          if (mounted) setState(() {});
        },
      );
    }

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 0),
        child: Row(children: [
          IconButton(icon: const Icon(Icons.close, size: 28), onPressed: widget.onExit),
          Expanded(
            child: ProgressBar(i / total * 100 + (status == 'right' ? 100 / total : 0)),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.favorite, size: 22, color: C.coral),
          const SizedBox(width: 4),
          Text('$hearts', style: ts(16, w: FontWeight.w800)),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${widget.lesson.title.toUpperCase()} · CÂU ${i + 1} / $total',
                style: ts(12, w: FontWeight.w800, c: C.primary)),
            const SizedBox(height: 4),
            Text(q.prompt, style: ts(26, w: FontWeight.w800, h: 1.15)),
            const SizedBox(height: 8),
            _exercise(q),
          ]),
        ),
      ),
      if (status == 'idle')
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: C.paper,
            border: Border(top: BorderSide(color: C.ink, width: 2.5)),
          ),
          child: Row(children: [
            Expanded(child: PopBtn('Kiểm tra', big: true, onTap: ready ? check : null)),
          ]),
        )
      else
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: status == 'right' ? C.success : C.error,
            border: const Border(top: BorderSide(color: C.ink, width: 2.5)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: pop(C.paper, circle: true, shadow: 0, border: 2),
                child: Icon(status == 'right' ? Icons.check : Icons.close),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(status == 'right' ? 'Tuyệt vời!' : 'Chưa chính xác',
                      style: ts(20, w: FontWeight.w800)),
                  if (status == 'wrong') Text(_hint(q), style: ts(14)),
                  if (status == 'wrong' && q.reviewWords.isNotEmpty)
                    Text('Đã thêm vào sổ từ vựng của bạn',
                        style: ts(12, w: FontWeight.w500)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            PopBtn('Tiếp tục', big: true, color: C.paper, textColor: C.ink, onTap: next),
          ]),
        ),
    ]);
  }
}

/// Hết tim: không có nút nạp miễn phí, chỉ đếm ngược tới lúc hồi tim (4 giờ / tim)
class _OutOfHearts extends StatefulWidget {
  final AppState state;
  final VoidCallback onQuit, onRegenerated;
  const _OutOfHearts(
      {required this.state, required this.onQuit, required this.onRegenerated});

  @override
  State<_OutOfHearts> createState() => _OutOfHeartsState();
}

class _OutOfHeartsState extends State<_OutOfHearts> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      widget.state.regenHearts();
      if (widget.state.hearts > 0) {
        _timer?.cancel();
        widget.onRegenerated(); // có tim lại -> quay về câu hỏi
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _left {
    final next = widget.state.nextHeartAt;
    if (next == null) return '--:--:--';
    var d = next.difference(DateTime.now());
    if (d.isNegative) d = Duration.zero;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) => Container(
        color: C.cream,
        padding: const EdgeInsets.all(32),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: Pip(size: 120, mood: 'sad')),
              const SizedBox(height: 16),
              Text('Hết tim rồi!',
                  textAlign: TextAlign.center, style: ts(30, w: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Bạn sẽ được hồi 1 tim sau mỗi 4 giờ.',
                  textAlign: TextAlign.center, style: ts(15, c: C.soft)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: pop(C.paper, shadow: 2, border: 2),
                child: Column(children: [
                  Text('TIM TIẾP THEO SAU', style: ts(12, w: FontWeight.w800, c: C.soft)),
                  const SizedBox(height: 4),
                  Text(_left, style: ts(32, w: FontWeight.w800)),
                ]),
              ),
              const SizedBox(height: 16),
              PopBtn('Quay lại lộ trình', color: C.paper, textColor: C.ink, onTap: widget.onQuit),
            ]),
      );
}
