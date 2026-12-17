import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/tts.dart';
import '../../models/question.dart';

/// Dạng 2: ghép từ. Chọn từ tiếng Anh ở cột trái, rồi chọn nghĩa ở cột phải.
class MatchExercise extends StatefulWidget {
  final Question q;
  final bool locked;
  final AnswerChanged onChanged;
  const MatchExercise(
      {super.key, required this.q, required this.locked, required this.onChanged});

  @override
  State<MatchExercise> createState() => _MatchExerciseState();
}

class _MatchExerciseState extends State<MatchExercise> {
  // thứ tự xáo trộn của cột phải
  late final List<int> order =
      List<int>.generate(widget.q.pairs.length, (i) => i)..shuffle();
  final matched = <int>{};
  int? left; // cặp đang chọn ở cột trái
  int? wrong; // ô cột phải đang nháy đỏ
  int mistakes = 0;

  void tapLeft(int i) {
    if (widget.locked || matched.contains(i)) return;
    speak(widget.q.pairs[i][0]);
    setState(() => left = i);
  }

  void tapRight(int j) {
    if (widget.locked || matched.contains(j) || left == null) return;
    if (left == j) {
      setState(() {
        matched.add(j);
        left = null;
      });
    } else {
      setState(() {
        mistakes++;
        wrong = j;
        left = null;
      });
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => wrong = null);
      });
    }
    // xong khi ghép hết; đúng khi không ghép sai lần nào
    widget.onChanged(matched.length == widget.q.pairs.length, mistakes == 0);
  }

  Widget _tile(String text, Color color, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          alignment: Alignment.center,
          decoration: pop(color, radius: 14, shadow: 3),
          child: Text(text,
              textAlign: TextAlign.center, style: ts(15, w: FontWeight.w800)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pairs = widget.q.pairs;
    final done = C.success.withValues(alpha: .5);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(children: [
          for (var i = 0; i < pairs.length; i++)
            _tile(pairs[i][0], matched.contains(i) ? done : (left == i ? C.warning : C.paper),
                () => tapLeft(i)),
        ]),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(children: [
          for (final j in order)
            _tile(pairs[j][1], matched.contains(j) ? done : (wrong == j ? C.error : C.paper),
                () => tapRight(j)),
        ]),
      ),
    ]);
  }
}
