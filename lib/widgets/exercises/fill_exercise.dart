import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/question.dart';

/// Dạng 5: điền vào chỗ trống bằng một từ cho sẵn
class FillExercise extends StatefulWidget {
  final Question q;
  final bool locked;
  final AnswerChanged onChanged;
  const FillExercise(
      {super.key, required this.q, required this.locked, required this.onChanged});

  @override
  State<FillExercise> createState() => _FillExerciseState();
}

class _FillExerciseState extends State<FillExercise> {
  String? sel;

  @override
  Widget build(BuildContext context) {
    final q = widget.q;
    final parts = q.sentence.split('___');
    final before = parts.first.trim();
    final after = parts.length > 1 ? parts.sublist(1).join('').trim() : '';

    final blank = Container(
      constraints: const BoxConstraints(minWidth: 84),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.ink, width: 3)),
      ),
      child: Text(sel ?? '',
          textAlign: TextAlign.center, style: ts(24, w: FontWeight.w800, c: C.primary)),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: pop(C.paper, radius: 16),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (before.isNotEmpty) Text(before, style: ts(24, w: FontWeight.w800)),
            blank,
            if (after.isNotEmpty) Text(after, style: ts(24, w: FontWeight.w800)),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Wrap(spacing: 10, runSpacing: 12, children: [
        for (final o in q.options)
          GestureDetector(
            onTap: widget.locked
                ? null
                : () {
                    setState(() => sel = o);
                    widget.onChanged(true, o == q.answer);
                  },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: pop(sel == o ? C.primary : C.paper, radius: 14, shadow: 3),
              child: Text(o,
                  style: ts(18, w: FontWeight.w800, c: sel == o ? Colors.white : C.ink)),
            ),
          ),
      ]),
    ]);
  }
}
