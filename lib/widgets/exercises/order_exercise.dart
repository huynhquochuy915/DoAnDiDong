import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/question.dart';

/// Dạng 4: sắp xếp các từ thành câu đúng (cho sẵn nghĩa tiếng Việt)
class OrderExercise extends StatefulWidget {
  final Question q;
  final bool locked;
  final AnswerChanged onChanged;
  const OrderExercise(
      {super.key, required this.q, required this.locked, required this.onChanged});

  @override
  State<OrderExercise> createState() => _OrderExerciseState();
}

class _OrderExerciseState extends State<OrderExercise> {
  late final List<String> shuffled = _shuffle();
  final picked = <int>[]; // chỉ số (trong shuffled) theo thứ tự người học chọn

  List<String> _shuffle() {
    final w = [...widget.q.words];
    final target = widget.q.words.join(' ');
    for (var t = 0; t < 10 && w.length > 1; t++) {
      w.shuffle();
      if (w.join(' ') != target) break; // tránh trường hợp xáo ra đúng sẵn
    }
    return w;
  }

  void _changed() {
    final attempt = picked.map((i) => shuffled[i]).join(' ');
    widget.onChanged(
        picked.length == shuffled.length, attempt == widget.q.words.join(' '));
  }

  void add(int i) {
    if (widget.locked || picked.contains(i)) return;
    setState(() => picked.add(i));
    _changed();
  }

  void remove(int i) {
    if (widget.locked) return;
    setState(() => picked.remove(i));
    _changed();
  }

  Widget _chip(String t, VoidCallback? onTap, {Color color = C.paper}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: pop(color, radius: 12, shadow: 2, border: 2),
          child: Text(t, style: ts(17, w: FontWeight.w800)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.sky.withValues(alpha: .3),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.ink, width: 2),
        ),
        child: Row(children: [
          const Icon(Icons.translate, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text(widget.q.sentence, style: ts(18))),
        ]),
      ),
      const SizedBox(height: 16),
      Container(
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.all(12),
        decoration: pop(C.paper, radius: 16, shadow: 0),
        child: picked.isEmpty
            ? Text('Nhấn vào các từ bên dưới để ghép thành câu',
                style: ts(14, c: C.soft, w: FontWeight.w500))
            : Wrap(spacing: 8, runSpacing: 8, children: [
                for (final i in picked) _chip(shuffled[i], () => remove(i), color: C.warning),
              ]),
      ),
      const SizedBox(height: 20),
      Wrap(spacing: 8, runSpacing: 10, children: [
        for (var i = 0; i < shuffled.length; i++)
          picked.contains(i)
              ? Opacity(opacity: .25, child: _chip(shuffled[i], null))
              : _chip(shuffled[i], () => add(i)),
      ]),
    ]);
  }
}
