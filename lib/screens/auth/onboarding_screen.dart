import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/placement_data.dart';
import '../../models/prefs.dart';
import '../../widgets/phone_frame.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';
import '../../widgets/progress_bar.dart';
import 'placement_test_screen.dart';

/* ---------- OnboardingScreen 3 bước ---------- */

class _Opt {
  final String id, title, sub;
  final Widget icon;
  final Color tint;
  _Opt(this.id, this.title, this.sub, this.icon, this.tint);
}

class _Step {
  final String title, bubble;
  final List<_Opt> opts;
  _Step(this.title, this.bubble, this.opts);
}

class OnboardingScreen extends StatefulWidget {
  /// [startLesson]: bài bắt đầu trên lộ trình (0 nếu không làm bài kiểm tra đầu vào)
  final void Function(Prefs prefs, int startLesson) onDone;
  final VoidCallback onExit;
  const OnboardingScreen({super.key, required this.onDone, required this.onExit});

  @override
  State<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends State<OnboardingScreen> {
  int step = 0;
  final sel = <String?>[null, null, null];
  PlacementResult? placement; // kết quả bài kiểm tra đầu vào (nếu đã làm)

  Widget _num(String n) => Text(n, style: ts(24, w: FontWeight.w800));

  late final steps = [
    _Step('Bạn mới bắt đầu học tiếng Anh?', 'Pip sẽ chọn điểm xuất phát phù hợp cho bạn.', [
      _Opt('new', 'Mới bắt đầu', 'Học từ những từ vựng cơ bản đầu tiên',
          const Icon(Icons.eco, size: 28), C.success),
      _Opt('some', 'Đã biết chút ít', 'Bắt đầu ở trình độ sơ cấp',
          const Icon(Icons.auto_awesome, size: 28), C.sky),
    ]),
    _Step('Mục tiêu học của bạn là gì?', 'Chọn lý do quan trọng nhất với bạn.', [
      _Opt('Travel', 'Du lịch', 'Đặt món ăn, hỏi đường, kết bạn quốc tế',
          const Icon(Icons.flight, size: 28), C.sky),
      _Opt('Career', 'Công việc', 'Họp hành, viết email và phỏng vấn',
          const Icon(Icons.work, size: 28), C.bubble),
      _Opt('School', 'Học tập', 'Thi cử, viết bài và giao tiếp trên lớp',
          const Icon(Icons.school, size: 28), C.success),
    ]),
    _Step('Mỗi ngày bạn học bao lâu?', 'Thói quen nhỏ mỗi ngày tạo nên kết quả lớn.', [
      _Opt('5', '5 phút / ngày', 'Nhẹ nhàng · khoảng 1 bài học', _num('5'), C.success),
      _Opt('10', '10 phút / ngày', 'Đều đặn · khoảng 2 bài học', _num('10'), C.warning),
      _Opt('15', '15 phút / ngày', 'Tập trung · khoảng 3 bài học', _num('15'), C.bubble),
    ]),
  ];

  void next() {
    if (step < 2) {
      setState(() => step++);
      return;
    }
    final p = placement;
    final level = p?.prefsLevel ?? (sel[0] == 'new' ? 'Beginner' : 'Elementary');
    widget.onDone(Prefs(level, sel[1]!, int.parse(sel[2]!)), p?.startLesson ?? 0);
  }

  /// Mở bài kiểm tra đầu vào; nhận lại kết quả (null nếu người dùng thoát / chọn "Để sau").
  Future<void> _openPlacementTest() async {
    final r = await Navigator.of(context).push<PlacementResult>(
      MaterialPageRoute<PlacementResult>(
        builder: (_) => const PhoneFrame(child: PlacementTestScreen()),
      ),
    );
    if (r == null || !mounted) return;
    setState(() {
      placement = r;
      sel[0] = r.level == 'A2' ? 'some' : 'new';
    });
  }

  Widget _placementBox() {
    final r = placement;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: r == null
          ? OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: C.cream,
                foregroundColor: C.primary,
                side: const BorderSide(color: C.ink, width: 1.8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _openPlacementTest,
              icon: const Icon(Icons.quiz_outlined, size: 18),
              label: Text(
                'Làm bài kiểm tra đầu vào (2 phút · khuyên dùng)',
                style: ts(13, w: FontWeight.w800, c: C.primary),
              ),
            )
          : Container(
              padding: const EdgeInsets.all(12),
              decoration: pop(C.success.withValues(alpha: .25),
                  shadow: 0, border: 2),
              child: Row(children: [
                const Icon(Icons.verified, size: 22, color: C.successDark),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Kết quả: ${r.label} · đúng ${r.correct}/${r.total} câu',
                    style: ts(14, w: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: _openPlacementTest,
                  child: Text('Làm lại',
                      style: ts(13, w: FontWeight.w800, c: C.primary)),
                ),
              ]),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = steps[step];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 0),
        child: Row(children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, size: 26),
            onPressed: () => step == 0 ? widget.onExit() : setState(() => step--),
          ),
          Expanded(child: ProgressBar((step + 1) / 3 * 100, color: C.primary)),
          const SizedBox(width: 10),
          Text('${step + 1}/3', style: ts(14, w: FontWeight.w800, c: C.soft)),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Pip(size: 74),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: pop(C.paper, shadow: 2, border: 2),
                  child: Text(s.bubble, style: ts(15)),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Text(s.title, style: ts(28, w: FontWeight.w800, h: 1.15)),
            const SizedBox(height: 20),
            for (final o in s.opts)
              GestureDetector(
                onTap: () => setState(() {
                  sel[step] = o.id;
                  if (step == 0) placement = null; // tự chọn tay thì bỏ kết quả kiểm tra
                }),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: pop(sel[step] == o.id ? C.warning : C.paper),
                  child: Row(children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: pop(o.tint, radius: 12, shadow: 0, border: 2),
                      child: o.icon,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(o.title, style: ts(18, w: FontWeight.w800)),
                        Text(o.sub, style: ts(14, w: FontWeight.w500)),
                      ]),
                    ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: pop(sel[step] == o.id ? C.ink : C.paper,
                          circle: true, shadow: 0, border: 2),
                      child: sel[step] == o.id
                          ? const Icon(Icons.check, size: 16, color: C.cream)
                          : null,
                    ),
                  ]),
                ),
              ),
            if (step == 0) _placementBox(),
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
            child: PopBtn(step == 2 ? 'Tạo lộ trình học →' : 'Tiếp tục →',
                big: true, onTap: sel[step] == null ? null : next),
          ),
        ]),
      ),
    ]);
  }
}
