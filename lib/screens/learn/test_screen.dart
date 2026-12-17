import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/grading_display.dart';
import '../../core/theme.dart';
import '../../database/database_helper.dart';
import '../../database/models/ket_qua_kiem_tra_model.dart';
import '../../models/question.dart';
import '../../widgets/exercises/choice_exercise.dart';
import '../../widgets/exercises/fill_exercise.dart';
import '../../widgets/exercises/match_exercise.dart';
import '../../widgets/exercises/order_exercise.dart';
import '../../widgets/exercises/typing_exercise.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';
import '../../widgets/progress_bar.dart';

/// Kết quả một lần làm xong bài kiểm tra
class TestOutcome {
  final int right, total, seconds;
  final Map<String, int> skills; // kỹ năng -> % đúng (0..100)
  final List<Question> missed; // các câu làm sai
  const TestOutcome({
    required this.right,
    required this.total,
    required this.seconds,
    required this.skills,
    required this.missed,
  });

  int get percent => percentOf(right, total);
  int get wrong => total - right;
  bool get passed => percent >= kTestPassPercent;
}

/// Bài kiểm tra cuối khoá. Khác với màn hình bài học (LessonScreen):
///  - không mất tim, không báo đúng/sai ngay sau mỗi câu (giống thi thật);
///  - chấm điểm ở cuối, hiện thang đánh giá, so với lần làm trước và liệt kê câu sai;
///  - từ làm sai được đưa vào sổ từ vựng như bình thường.
/// Được mở bằng Navigator.push từ RootScreen (xem _startFinalTest).
class TestScreen extends StatefulWidget {
  final List<Question> questions;
  final KetQuaKiemTraModel? previous; // lần làm trước (null nếu là lần đầu)
  final FutureOr<void> Function(TestOutcome outcome) onFinished; // lưu kết quả; gọi 1 lần mỗi lượt
  final void Function(List<List<String>> words) onMistake; // từ sai -> sổ từ vựng
  final VoidCallback onExit;
  const TestScreen({
    super.key,
    required this.questions,
    required this.previous,
    required this.onFinished,
    required this.onMistake,
    required this.onExit,
  });

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  late List<Question> qs;
  late DateTime _startedAt;
  int i = 0;
  bool ready = false, correct = false;
  final results = <bool>[];
  TestOutcome? outcome;
  int? _prevPercent; // điểm lần trước (để so sánh)
  int? vsPrev; // chênh lệch so với lần trước, tính lúc nộp bài
  bool _submitting = false; // chặn thao tác nộp lặp trong lúc lưu
  String? _saveWarning; // cảnh báo nếu kết quả tính được nhưng chưa lưu được vào SQLite

  @override
  void initState() {
    super.initState();
    _prevPercent = widget.previous?.phanTram;
    _reset();
  }

  void _reset() {
    qs = [...widget.questions]..shuffle();
    _startedAt = DateTime.now();
    i = 0;
    ready = false;
    correct = false;
    results.clear();
    outcome = null;
    vsPrev = null;
    _submitting = false;
    _saveWarning = null;
  }

  void onAnswer(bool r, bool c) => setState(() {
        ready = r;
        correct = c;
      });

  Future<void> next() async {
    // Chặn double tap để không ghi trùng câu trả lời hoặc lưu kết quả nhiều lần.
    if (_submitting || !ready || outcome != null) return;

    setState(() => _submitting = true);
    results.add(correct);

    if (i + 1 < qs.length) {
      setState(() {
        i++;
        ready = false;
        correct = false;
        _submitting = false;
      });
      return;
    }

    await _finish();
  }

  Future<void> _finish() async {
    final total = <String, int>{}, ok = <String, int>{};
    final missed = <Question>[];
    for (var k = 0; k < qs.length; k++) {
      final skill = DatabaseHelper.skillOf(qs[k].type);
      total[skill] = (total[skill] ?? 0) + 1;
      if (results[k]) {
        ok[skill] = (ok[skill] ?? 0) + 1;
      } else {
        missed.add(qs[k]);
      }
    }

    final o = TestOutcome(
      right: results.where((r) => r).length,
      total: qs.length,
      seconds: DateTime.now().difference(_startedAt).inSeconds,
      skills: {
        for (final e in total.entries) e.key: percentOf(ok[e.key] ?? 0, e.value)
      },
      missed: missed,
    );

    // Chỉ ghi từ sai vào sổ từ vựng sau khi người học đã hoàn thành toàn bộ bài.
    final reviewWords = <List<String>>[
      for (final q in missed) ...q.reviewWords,
    ];

    String? saveWarning;
    try {
      // Chờ SQLite hoàn tất trước khi hiển thị kết quả/lịch sử.
      await widget.onFinished(o);
    } catch (_) {
      // Vẫn cho người học xem điểm, nhưng nói rõ nếu không thể lưu lịch sử.
      saveWarning = 'Điểm của bạn đã được tính, nhưng chưa lưu được lịch sử. Vui lòng thử lại sau.';
    }

    if (reviewWords.isNotEmpty) widget.onMistake(reviewWords);
    if (!mounted) return;

    final prev = _prevPercent;
    _prevPercent = o.percent; // lượt làm lại sẽ so với lượt vừa hoàn thành
    setState(() {
      outcome = o;
      vsPrev = prev == null ? null : o.percent - prev;
      _saveWarning = saveWarning;
      _submitting = false;
    });
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thoát bài kiểm tra?'),
        content: const Text('Tiến trình của lần làm bài này sẽ không được lưu.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Làm tiếp')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Thoát')),
        ],
      ),
    );
    if (leave == true && !_submitting) widget.onExit();
  }

  Widget _exercise(Question q) {
    switch (q.type) {
      case QType.choice:
        return ChoiceExercise(key: ValueKey(i), q: q, locked: false, onChanged: onAnswer);
      case QType.match:
        return MatchExercise(key: ValueKey(i), q: q, locked: false, onChanged: onAnswer);
      case QType.listenType:
        return TypingExercise(key: ValueKey(i), q: q, locked: false, onChanged: onAnswer);
      case QType.order:
        return OrderExercise(key: ValueKey(i), q: q, locked: false, onChanged: onAnswer);
      case QType.fill:
        return FillExercise(key: ValueKey(i), q: q, locked: false, onChanged: onAnswer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = outcome;
    if (o != null) return _result(o);

    final q = qs[i];
    final total = qs.length;
    final last = i + 1 == total;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 0),
        child: Row(children: [
          IconButton(
            icon: const Icon(Icons.close, size: 28),
            onPressed: _submitting ? null : _confirmExit,
          ),
          Expanded(child: ProgressBar((i + 1) / total * 100)),
          const SizedBox(width: 12),
          Text('${i + 1}/$total', style: ts(16, w: FontWeight.w800)),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('KIỂM TRA CUỐI KHÓA · CÂU ${i + 1} / $total',
                style: ts(12, w: FontWeight.w800, c: C.grape)),
            const SizedBox(height: 4),
            Text(q.prompt, style: ts(26, w: FontWeight.w800, h: 1.15)),
            const SizedBox(height: 8),
            _exercise(q),
          ]),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: C.paper,
          border: Border(top: BorderSide(color: C.ink, width: 2.5)),
        ),
        child: Row(children: [
          Expanded(
              child: PopBtn(last ? 'Nộp bài' : 'Câu tiếp theo',
                  big: true, onTap: ready && !_submitting ? () => next() : null)),
        ]),
      ),
    ]);
  }

  /* ---------- Màn hình kết quả ---------- */

  String _mmss(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  String _skillVi(String k) {
    switch (k) {
      case 'Reading':
        return 'Đọc';
      case 'Listening':
        return 'Nghe';
      case 'Speaking':
        return 'Nói';
      case 'Writing':
        return 'Viết';
      default:
        return k;
    }
  }

  String _answerOf(Question q) => q.type == QType.match
      ? q.pairs.map((p) => '${p[0]} = ${p[1]}').join(' · ')
      : q.correctText;

  Widget _result(TestOutcome o) {
    final g = gradeOf(o.percent);
    final gv = gradeDisplayOf(o.percent);

    // kỹ năng yếu nhất (chỉ nêu khi có từ 2 kỹ năng và kỹ năng đó chưa đạt 100%)
    String? weak;
    if (o.skills.length >= 2) {
      final w = o.skills.entries.reduce((a, b) => a.value <= b.value ? a : b);
      if (w.value < 100) weak = w.key;
    }

    final d = vsPrev;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), children: [
      Center(child: Pip(size: 110, mood: o.passed ? 'cheer' : 'sad')),
      const SizedBox(height: 8),
      Center(
        child: Text(o.passed ? 'ĐẠT YÊU CẦU' : 'CHƯA ĐẠT (cần ≥ $kTestPassPercent%)',
            style: ts(14, w: FontWeight.w800, c: o.passed ? C.successDark : C.errorDark)),
      ),
      // ----- Thẻ điểm chính -----
      Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(16),
        decoration: pop(g.color, radius: 24),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(g.icon, size: 32),
            const SizedBox(width: 8),
            Text(g.meaning, style: ts(28, w: FontWeight.w800)),
          ]),
          const SizedBox(height: 4),
          Text('${o.percent}%', style: ts(48, w: FontWeight.w800, h: 1.1)),
          Text('${o.right} câu đúng · ${o.wrong} câu sai',
              style: ts(14, w: FontWeight.w700)),
          Text('Thời gian: ${_mmss(o.seconds)}', style: ts(13, w: FontWeight.w500)),
          const SizedBox(height: 8),
          Text(gv.messageVi,
              textAlign: TextAlign.center, style: ts(14, w: FontWeight.w500, h: 1.3)),
          if (gv.nextStepVi.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(gv.nextStepVi,
                textAlign: TextAlign.center, style: ts(12, w: FontWeight.w500, h: 1.3)),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: C.paper,
              foregroundColor: C.ink,
              side: const BorderSide(color: C.ink, width: 1.8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => showGradingScaleDialog(context),
            icon: const Icon(Icons.grading_rounded, size: 16),
            label: Text('Xem thang đánh giá (${gv.cefr})',
                style: ts(12.5, w: FontWeight.w800)),
          ),
        ]),
      ),
      if (_saveWarning != null) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: pop(C.warning, radius: 14, shadow: 0, border: 2),
          child: Text(_saveWarning!, style: ts(12, w: FontWeight.w600)),
        ),
      ],
      // ----- So sánh với lần trước -----
      if (d != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: pop(C.paper, radius: 16, shadow: 2, border: 2),
            child: Row(children: [
              Icon(
                  d > 0
                      ? Icons.trending_up
                      : d < 0
                          ? Icons.trending_down
                          : Icons.trending_flat,
                  color: d > 0
                      ? C.successDark
                      : d < 0
                          ? C.errorDark
                          : C.soft),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    d > 0
                        ? 'Tăng $d điểm so với lần trước. Bạn đang tiến bộ!'
                        : d < 0
                            ? 'Thấp hơn ${-d} điểm so với lần trước. Cố gắng ôn thêm nhé!'
                            : 'Bằng điểm với lần kiểm tra trước.',
                    style: ts(14)),
              ),
            ]),
          ),
        ),
      // ----- Điểm theo kỹ năng -----
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: pop(C.paper, radius: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Phân tích theo kỹ năng', style: ts(18, w: FontWeight.w800)),
          const SizedBox(height: 12),
          for (final e in o.skills.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                SizedBox(width: 80, child: Text(_skillVi(e.key), style: ts(14, w: FontWeight.w800))),
                Expanded(child: ProgressBar(e.value.toDouble(), color: C.grape)),
                const SizedBox(width: 8),
                SizedBox(
                    width: 40,
                    child: Text('${e.value}%',
                        textAlign: TextAlign.right, style: ts(14, w: FontWeight.w800))),
              ]),
            ),
          if (weak != null)
            Text('Cần luyện thêm: ${_skillVi(weak)}', style: ts(14, c: C.errorDark)),
        ]),
      ),
      // ----- Các câu làm sai -----
      if (o.missed.isNotEmpty) ...[
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: pop(C.paper, radius: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Các câu làm sai (${o.missed.length})',
                style: ts(18, w: FontWeight.w800)),
            Text('Từ vựng liên quan từ các câu sai đã được thêm vào sổ từ vựng của bạn.',
                style: ts(12, c: C.soft, w: FontWeight.w500)),
            for (final q in o.missed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(q.prompt, style: ts(14, w: FontWeight.w800)),
                  if (q.type == QType.fill || q.type == QType.order)
                    Text(q.sentence, style: ts(13, c: C.soft, w: FontWeight.w500)),
                  Text('Đáp án: ${_answerOf(q)}',
                      style: ts(14, c: C.successDark, w: FontWeight.w800)),
                ]),
              ),
          ]),
        ),
      ],
      const SizedBox(height: 20),
      PopBtn('Làm lại bài kiểm tra',
          color: C.paper, textColor: C.ink, onTap: () => setState(_reset)),
      const SizedBox(height: 12),
      PopBtn('Quay lại lộ trình học', big: true, onTap: widget.onExit),
    ]);
  }
}
