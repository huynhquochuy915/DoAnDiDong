import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/tts.dart';
import '../../models/question.dart';

/// Dạng 3: nghe rồi gõ lại câu tiếng Anh
class TypingExercise extends StatefulWidget {
  final Question q;
  final bool locked;
  final AnswerChanged onChanged;
  const TypingExercise(
      {super.key, required this.q, required this.locked, required this.onChanged});

  @override
  State<TypingExercise> createState() => _TypingExerciseState();
}

class _TypingExerciseState extends State<TypingExercise> {
  final c = TextEditingController();
  final focus = FocusNode();

  @override
  void dispose() {
    c.dispose();
    focus.dispose();
    super.dispose();
  }

  // bỏ qua hoa/thường và dấu câu khi so sánh
  String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  @override
  Widget build(BuildContext context) {
    final text = widget.q.say ?? widget.q.answer;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(
        child: GestureDetector(
          onTap: () => speak(text),
          child: Container(
            margin: const EdgeInsets.only(top: 20),
            width: 96,
            height: 96,
            decoration: pop(C.sky, radius: 24),
            child: const Icon(Icons.volume_up, size: 40),
          ),
        ),
      ),
      const SizedBox(height: 24),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => focus.requestFocus(), // bấm vào đâu trong khung cũng focus
        child: Container(
          decoration: pop(C.paper, radius: 14),
          child: TextField(
            controller: c,
            focusNode: focus,
            autofocus: true, // tự mở bàn phím khi vào câu này
            enabled: !widget.locked,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            cursorColor: C.primary,
            autocorrect: false,
            enableSuggestions: false,
            style: ts(18, w: FontWeight.w600),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Gõ lại câu tiếng Anh bạn nghe được',
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            onChanged: (v) => widget.onChanged(
                v.trim().isNotEmpty, _norm(v) == _norm(widget.q.answer)),
          ),
        ),
      ),
    ]);
  }
}