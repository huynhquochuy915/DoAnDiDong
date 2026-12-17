import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/tts.dart';
import '../../data/vocab_data.dart';
import '../../models/vocab_card.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';
import '../../firebase/firebase_service.dart';
/* ---------- Sổ từ vựng (flashcard + lặp lại ngắt quãng) ---------- */

class NotebookTab extends StatefulWidget {
  final List<VocabCard> cards;
  final VoidCallback onChanged; // báo cho app lưu lại sau mỗi thay đổi
  final VoidCallback onReviewed; // báo cho app: vừa ôn xong một thẻ (tính nhiệm vụ)
  const NotebookTab(
      {super.key, required this.cards, required this.onChanged, required this.onReviewed});
  @override
  State<NotebookTab> createState() => _NotebookState();
}

class _NotebookState extends State<NotebookTab> {
  String view = 'review';
  bool onlySaved = false, flip = false, adding = false;
  final en = TextEditingController(), vi = TextEditingController();

  List<VocabCard> get cards => widget.cards;
  List<VocabCard> get due => cards.where((c) => c.due).toList();

  @override
  void dispose() {
    en.dispose();
    vi.dispose();
    super.dispose();
  }

  /// Chấm độ nhớ: Again/Hard/Good/Easy -> hẹn ôn lại sau 10 phút/1 ngày/3 ngày/7 ngày
  void rate(int r) {
    final cur = due.first;
    const gaps = [
      Duration(minutes: 10),
      Duration(days: 1),
      Duration(days: 3),
      Duration(days: 7),
    ];
    setState(() {
      flip = false;
      cur.box = r == 0 ? 0 : max(cur.box, r);
      cur.scheduleIn(gaps[r]);
    });
    widget.onChanged();
    widget.onReviewed();
  }

  void add() {
    if (en.text.trim().isEmpty || vi.text.trim().isEmpty) return;
    setState(() {
      cards.insert(0,
          VocabCard(DateTime.now().millisecondsSinceEpoch, en.text.trim(), vi.text.trim(), '', '', saved: true));
      en.clear();
      vi.clear();
      adding = false;
    });
    widget.onChanged();
  }

  Widget _pillBtn(String id, String label) => GestureDetector(
        onTap: () => setState(() => view = id),
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: pop(view == id ? C.ink : C.paper, radius: 99, shadow: 2, border: 2),
          child: Text(label,
              style: ts(14, w: FontWeight.w800, c: view == id ? C.cream : C.ink)),
        ),
      );

  Widget _empty(String title, String body, String btn, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Pip(size: 90),
          const SizedBox(height: 8),
          Text(title, style: ts(20, w: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(body,
              textAlign: TextAlign.center, style: ts(14, c: C.soft, w: FontWeight.w500)),
          const SizedBox(height: 16),
          PopBtn(btn, color: C.paper, textColor: C.ink, onTap: onTap),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return _empty('Chưa có từ vựng nào', 'Thêm từ đầu tiên bằng nút + phía trên.',
          'Thêm bộ từ mẫu', () {
            setState(() => cards.addAll(starterCards()));
            widget.onChanged();
          });
    }
    final cur = due.isEmpty ? null : due.first;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          _pillBtn('review', 'Ôn tập · ${due.length}'),
          _pillBtn('all', 'Tất cả · ${cards.length}'),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => adding = !adding),
            child: Container(
              width: 44,
              height: 44,
              decoration: pop(C.warning, circle: true, shadow: 2, border: 2),
              child: const Icon(Icons.add, size: 22),
            ),
          ),
        ]),
        if (adding)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(12),
            decoration: pop(C.paper),
            child: Column(children: [
              _input(en, 'Từ tiếng Anh'),
              const SizedBox(height: 10),
              _input(vi, 'Nghĩa tiếng Việt'),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: PopBtn('Lưu từ mới', color: C.success, textColor: C.ink, onTap: add)),
              ]),
            ]),
          ),
        const SizedBox(height: 16),
        if (view == 'review')
          (cur == null
              ? _empty('Bạn đã ôn xong hết!', 'Chưa có thẻ từ nào cần ôn ngay lúc này.', 'Xem tất cả từ',
                  () => setState(() => view = 'all'))
              : _review(cur))
        else
          _all(),
      ]),
    );
  }

  Widget _input(TextEditingController c, String hint) => Container(
        decoration: pop(Colors.white, radius: 12, shadow: 2, border: 2),
        child: TextField(
          controller: c,
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      );

  Widget _review(VocabCard cur) {
    const rates = [
      ['Học lại', '10 phút', 0xFFFF6B5E],
      ['Khó', '1 ngày', 0xFFFFC83D],
      ['Tốt', '3 ngày', 0xFF4CC3FF],
      ['Dễ', '7 ngày', 0xFF2EC4A0],
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GestureDetector(
        onTap: () => setState(() => flip = true),
        child: Container(
          height: 256,
          padding: const EdgeInsets.all(20),
          decoration: pop(flip ? C.warning : C.sky, radius: 24),
          child: flip
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(cur.vi, textAlign: TextAlign.center, style: ts(30, w: FontWeight.w800)),
                  if (cur.example.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('"${cur.example}"',
                        textAlign: TextAlign.center,
                        style: ts(15, w: FontWeight.w500).copyWith(fontStyle: FontStyle.italic)),
                  ],
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => speak(cur.en),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: pop(C.paper, circle: true, shadow: 2, border: 2),
                      child: const Icon(Icons.volume_up, size: 20),
                    ),
                  ),
                ])
              : Stack(children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Text('HỘP ${cur.box + 1}/4', style: ts(12, w: FontWeight.w800)),
                  ),
                  Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(cur.en, style: ts(36, w: FontWeight.w800)),
                      Text(cur.ipa, style: ts(15)),
                    ]),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Text('Nhấn để lật thẻ', style: ts(14)),
                  ),
                ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          GestureDetector(
            onTap: () {
              setState(() => cur.saved = !cur.saved);
              widget.onChanged();
            },
            child: Row(children: [
              Icon(cur.saved ? Icons.bookmark : Icons.bookmark_border,
                  color: cur.saved ? C.warning : C.ink),
              const SizedBox(width: 4),
              Text(cur.saved ? 'Đã đánh dấu' : 'Đánh dấu', style: ts(14, w: FontWeight.w800)),
            ]),
          ),
          const Spacer(),
          Text('Còn ${due.length} từ hôm nay', style: ts(14, c: C.soft)),
        ]),
      ),
      Opacity(
        opacity: flip ? 1 : .4,
        child: IgnorePointer(
          ignoring: !flip,
          child: Row(children: [
            for (var i = 0; i < rates.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => rate(i),
                  child: Container(
                    height: 56,
                    margin: EdgeInsets.only(right: i == 3 ? 0 : 8),
                    decoration: pop(Color(rates[i][2] as int), radius: 12),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(rates[i][0] as String, style: ts(14, w: FontWeight.w800)),
                      Text(rates[i][1] as String, style: ts(11)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    ]);
  }

  Widget _all() {
    final list = onlySaved ? cards.where((c) => c.saved).toList() : cards;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
        alignment: Alignment.centerLeft,
        child: GestureDetector(
          onTap: () => setState(() => onlySaved = !onlySaved),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: pop(onlySaved ? C.warning : C.paper, radius: 99, shadow: 2, border: 2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.bookmark_border, size: 16),
              const SizedBox(width: 6),
              Text('Chỉ từ đã đánh dấu', style: ts(14, w: FontWeight.w800)),
            ]),
          ),
        ),
      ),
      if (list.isEmpty)
        _empty('Chưa có từ đánh dấu', 'Đánh dấu những từ khó để tìm và ôn lại nhanh hơn.',
            'Hiện tất cả từ', () => setState(() => onlySaved = false)),
      for (final c in list)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
          decoration: pop(C.paper, shadow: 2, border: 2),
          child: Row(children: [
            GestureDetector(
              onTap: () => speak(c.en),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: C.sky, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.volume_up, size: 18),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${c.en}  ${c.ipa}', style: ts(15, w: FontWeight.w800)),
                Text(c.vi, style: ts(14, c: C.soft, w: FontWeight.w500)),
                const SizedBox(height: 4),
                Row(children: [
                  for (var n = 0; n < 4; n++)
                    Container(
                      width: 20,
                      height: 6,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: n <= c.box ? C.success : C.ink.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Text(c.dueLabel, style: ts(11, w: FontWeight.w800, c: C.soft)),
                ]),
              ]),
            ),
            IconButton(
              icon: Icon(c.saved ? Icons.bookmark : Icons.bookmark_border,
                  color: c.saved ? C.warning : C.soft),
              onPressed: () {
                setState(() => c.saved = !c.saved);
                widget.onChanged();
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: C.soft),
              onPressed: () {
                setState(() => cards.remove(c));
                FirebaseService.instance.deleteCloudCard(c.id);
                widget.onChanged();
              },
            ),
          ]),
        ),
    ]);
  }
}
