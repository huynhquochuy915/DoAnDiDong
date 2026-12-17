import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/tts.dart';
import '../../models/question.dart';

/// Dạng 1: trắc nghiệm (có thể kèm nút nghe)
class ChoiceExercise extends StatefulWidget {
  final Question q;
  final bool locked;
  final AnswerChanged onChanged;
  const ChoiceExercise(
      {super.key, required this.q, required this.locked, required this.onChanged});

  @override
  State<ChoiceExercise> createState() => _ChoiceExerciseState();
}

class _ChoiceExerciseState extends State<ChoiceExercise> {
  String? sel;

  @override
  Widget build(BuildContext context) {
    final q = widget.q;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (q.say != null)
        Center(
          child: GestureDetector(
            onTap: () => speak(q.say!),
            child: Container(
              margin: const EdgeInsets.only(top: 20),
              width: 96,
              height: 96,
              decoration: pop(C.sky, radius: 24),
              child: const Icon(Icons.volume_up,
                  size: 40, semanticLabel: 'Nghe phát âm'),
            ),
          ),
        ),
      const SizedBox(height: 20),
      for (final o in q.options)
        Semantics(
          button: true,
          selected: sel == o,
          enabled: !widget.locked,
          label: o,
          excludeSemantics: true,
          child: GestureDetector(
          onTap: widget.locked
              ? null
              : () {
                  setState(() => sel = o);
                  widget.onChanged(true, o == q.answer);
                },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: pop(sel == o ? C.primary : C.paper),
            child: Row(children: [
              Expanded(
                  child: Text(o,
                      style: ts(16, c: sel == o ? Colors.white : C.ink))),
              if (sel == o)
                const Icon(Icons.check, size: 20, color: Colors.white),
            ]),
          ),
        ),
        ),
    ]);
  }
}
