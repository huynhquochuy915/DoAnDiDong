import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/tts.dart';
import '../../data/lesson_data.dart';
import '../../data/placement_data.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';
import '../../widgets/progress_bar.dart';

enum _Stage { intro, quiz, result }

/// Bài kiểm tra đầu vào (xếp trình độ A1 / A2).
///
/// Được mở bằng Navigator.push từ OnboardingScreen và trả về [PlacementResult]
/// qua Navigator.pop; trả về null nếu người dùng thoát giữa chừng / chọn "Để sau".
/// Giống bài thi thật: không mất tim, không báo đúng/sai sau từng câu.
class PlacementTestScreen extends StatefulWidget {
  const PlacementTestScreen({super.key});

  @override
  State<PlacementTestScreen> createState() => _PlacementTestScreenState();
}

class _PlacementTestScreenState extends State<PlacementTestScreen> {
  _Stage stage = _Stage.intro;
  int index = 0; // câu đang làm (0-based) = số câu đã trả lời
  int? selected;
  final flags = <bool>[]; // đúng/sai của từng câu đã trả lời
  PlacementResult? result;

  PlacementQuestion get q => kPlacementQuestions[index];

  String _lessonTitle(int i) =>
      lessons.length > i ? lessons[i].title : 'Bài ${i + 1}';

  void _answer(bool correct) {
    flags.add(correct);
    if (placementShouldStop(flags)) {
      var r = gradePlacement(flags);
      // lộ trình chưa đủ bài (ví dụ chưa đọc xong dữ liệu): học từ bài đầu
      if (r.startLesson >= lessons.length) r = r.withStart(0);
      setState(() {
        result = r;
        stage = _Stage.result;
      });
    } else {
      setState(() {
        index++;
        selected = null;
      });
    }
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: C.ink, width: 2.5),
        ),
        title: Text('Thoát bài kiểm tra?', style: ts(18, w: FontWeight.w900)),
        content: Text('Kết quả sẽ không được lưu.', style: ts(14.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Làm tiếp', style: ts(14, w: FontWeight.w800)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Thoát',
                style: ts(14, w: FontWeight.w800, c: C.errorDark)),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    switch (stage) {
      case _Stage.intro:
        return _intro();
      case _Stage.quiz:
        return _quiz();
      case _Stage.result:
        return _result(result!);
    }
  }

  // ------------------------------------------------------------- intro
  Widget _bullet(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: C.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: ts(14.5, w: FontWeight.w600))),
        ]),
      );

  Widget _intro() {
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Center(child: Pip(size: 96)),
            const SizedBox(height: 16),
            Text('Kiểm tra đầu vào', style: ts(28, w: FontWeight.w800, h: 1.15)),
            const SizedBox(height: 8),
            Text('Pip sẽ xếp bạn vào trình độ A1 hay A2 để bắt đầu đúng bài.',
                style: ts(15, w: FontWeight.w500, c: C.soft)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: pop(C.paper, shadow: 2, border: 2),
              child: Column(children: [
                _bullet(Icons.timer_outlined,
                    '${kPlacementQuestions.length} câu trắc nghiệm, khoảng 2 phút.'),
                _bullet(Icons.favorite_border,
                    'Không mất tim, không bị trừ điểm.'),
                _bullet(Icons.headphones,
                    'Có câu nghe: nhớ bật loa hoặc đeo tai nghe.'),
                _bullet(Icons.help_outline,
                    'Không chắc thì bấm "Tôi không biết", đừng đoán mò.'),
                _bullet(Icons.flash_on,
                    'Nếu phần đầu còn khó, bài sẽ dừng sớm sau $kQuestionsPerLevel câu.'),
              ]),
            ),
          ]),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: C.paper,
          border: Border(top: BorderSide(color: C.ink, width: 2.5)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: PopBtn('Bắt đầu →',
                  big: true, onTap: () => setState(() => stage = _Stage.quiz)),
            ),
          ]),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Để sau',
                style: ts(14, w: FontWeight.w800, c: C.soft)),
          ),
        ]),
      ),
    ]);
  }

  // -------------------------------------------------------------- quiz
  Widget _quiz() {
    final total = kPlacementQuestions.length;
    final isLast = index == total - 1;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 0),
        child: Row(children: [
          IconButton(
            icon: const Icon(Icons.close, size: 26),
            tooltip: 'Thoát',
            onPressed: _confirmExit,
          ),
          Expanded(child: ProgressBar(index / total * 100, color: C.primary)),
          const SizedBox(width: 10),
          Text('${index + 1}/$total',
              style: ts(14, w: FontWeight.w800, c: C.soft)),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          key: ValueKey(index), // sang câu mới thì cuộn về đầu
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: pop(C.sky, radius: 99, shadow: 0, border: 2),
              child: Text(placementSkillVi(q.skill),
                  style: ts(12, w: FontWeight.w800)),
            ),
            const SizedBox(height: 14),
            Text(q.prompt, style: ts(20, w: FontWeight.w800, h: 1.3)),
            if (q.say != null) ...[
              const SizedBox(height: 16),
              Center(
                child: GestureDetector(
                  onTap: () => speak(q.say!),
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: pop(C.sky, radius: 24),
                    child: const Icon(Icons.volume_up,
                        size: 40, semanticLabel: 'Nghe câu hỏi'),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text('Có thể nghe lại nhiều lần',
                    style: ts(12.5, w: FontWeight.w600, c: C.soft)),
              ),
            ],
            const SizedBox(height: 20),
            for (var i = 0; i < q.options.length; i++) _option(i),
          ]),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: C.paper,
          border: Border(top: BorderSide(color: C.ink, width: 2.5)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: PopBtn(isLast ? 'Xem kết quả →' : 'Tiếp tục →',
                  big: true,
                  onTap: selected == null
                      ? null
                      : () => _answer(selected == q.answerIndex)),
            ),
          ]),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => _answer(false),
            child: Text('Tôi không biết',
                style: ts(14, w: FontWeight.w800, c: C.soft)),
          ),
        ]),
      ),
    ]);
  }

  Widget _option(int i) {
    final on = selected == i;
    return Semantics(
      button: true,
      selected: on,
      label: q.options[i],
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => setState(() => selected = i),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: pop(on ? C.warning : C.paper),
          child: Row(children: [
            Expanded(child: Text(q.options[i], style: ts(16))),
            Container(
              width: 28,
              height: 28,
              decoration:
                  pop(on ? C.ink : C.paper, circle: true, shadow: 0, border: 2),
              child: on
                  ? const Icon(Icons.check, size: 16, color: C.cream)
                  : null,
            ),
          ]),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ result
  Widget _scoreRow(String label, int right, int total) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: ts(15, w: FontWeight.w600))),
          Text('$right/$total', style: ts(15, w: FontWeight.w800)),
        ]),
      );

  Widget _result(PlacementResult r) {
    final skipped = r.startLesson > 0;
    return Column(children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Center(child: Pip(size: 96, mood: 'cheer')),
            const SizedBox(height: 16),
            Text('Trình độ của bạn', style: ts(16, w: FontWeight.w700, c: C.soft)),
            const SizedBox(height: 4),
            Text(r.label, style: ts(30, w: FontWeight.w900, h: 1.15)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: pop(C.paper, shadow: 2, border: 2),
              child: Column(children: [
                _scoreRow('Tổng số câu đúng', r.correct, r.total),
                _scoreRow('Phần A1', r.a1Correct, r.a1Total),
                if (r.a2Total > 0) _scoreRow('Phần A2', r.a2Correct, r.a2Total),
              ]),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: pop(C.warning.withValues(alpha: .35),
                  shadow: 0, border: 2),
              child: Text(
                skipped
                    ? 'Pip đề xuất bạn bắt đầu từ bài "${_lessonTitle(r.startLesson)}" '
                        'và mở khóa các bài trước đó. Bạn vẫn có thể ôn lại bất cứ lúc nào.'
                    : 'Bạn sẽ bắt đầu từ bài đầu tiên của lộ trình.',
                style: ts(14.5, w: FontWeight.w600, h: 1.35),
              ),
            ),
          ]),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: C.paper,
          border: Border(top: BorderSide(color: C.ink, width: 2.5)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: PopBtn(
                  skipped
                      ? 'Bắt đầu từ bài "${_lessonTitle(r.startLesson)}"'
                      : 'Bắt đầu học →',
                  big: true,
                  onTap: () => Navigator.of(context).pop(r)),
            ),
          ]),
          if (skipped) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(r.withStart(0)),
              child: Text('Học từ bài đầu tiên',
                  style: ts(14, w: FontWeight.w800, c: C.soft)),
            ),
          ],
        ]),
      ),
    ]);
  }
}
