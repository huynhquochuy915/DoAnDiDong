import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/feedback.dart';
import '../../models/lesson.dart';
import '../../models/question.dart';
import '../../widgets/pip.dart';

/// 1. Horizontal topic divider on the learning path (e.g. "── Family & Food ──")
class PathTopicDivider extends StatelessWidget {
  final String title;

  const PathTopicDivider({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1B1740);
    const soft = Color(0xFF5F5C85);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 2,
              color: ink.withValues(alpha: 0.2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: soft,
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 2,
              color: ink.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }
}

/// 2. "JUMP AHEAD?" speech bubble + fast-forward circular node on the path
class JumpAheadNodeButton extends StatefulWidget {
  final String targetLabel;
  final VoidCallback onTap;

  const JumpAheadNodeButton({
    super.key,
    required this.targetLabel,
    required this.onTap,
  });

  @override
  State<JumpAheadNodeButton> createState() => _JumpAheadNodeButtonState();
}

class _JumpAheadNodeButtonState extends State<JumpAheadNodeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bobController;

  @override
  void initState() {
    super.initState();
    _bobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bobController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1B1740);
    const paper = Color(0xFFFFFDF7);
    const success = Color(0xFF2EC4A0);

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _bobController,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, -4 * _bobController.value),
                child: child,
              );
            },
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ink, width: 2.2),
                    boxShadow: const [
                      BoxShadow(color: ink, offset: Offset(2, 2)),
                    ],
                  ),
                  child: const Text(
                    'HỌC VƯỢT?',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: Color(0xFF0B7A60),
                    ),
                  ),
                ),
                CustomPaint(
                  size: const Size(14, 7),
                  painter: _BubblePointerPainter(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: success,
              shape: BoxShape.circle,
              border: Border.all(color: ink, width: 2.8),
              boxShadow: const [
                BoxShadow(color: ink, offset: Offset(4, 4)),
              ],
            ),
            child: const Icon(
              Icons.fast_forward_rounded,
              size: 40,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6E3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              widget.targetLabel,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BubblePointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = const Color(0xFFFFFDF7);
    final stroke = Paint()
      ..color = const Color(0xFF1B1740)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);

    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 3. Result returned when the user passes a Jump-Ahead test
class JumpAheadRewardResult {
  final int targetLessonIndex;
  final int rewardXp;
  final int rewardHearts;
  final String badgeTitle;

  const JumpAheadRewardResult({
    required this.targetLessonIndex,
    required this.rewardXp,
    required this.rewardHearts,
    required this.badgeTitle,
  });
}

/// Số câu của bài kiểm tra học vượt.
const int kJumpQuestionCount = 8;

/// Điểm đạt: 3/4 số câu (8 câu thì cần đúng 6).
int jumpPassMark(int total) => (total * 3 / 4).ceil();

/// Thưởng XP theo số bài được bỏ qua: 20 XP + 4 XP mỗi bài, tối đa 100 XP.
int jumpRewardXp(int skipped) => math.min(100, 20 + 4 * math.max(0, skipped));

/// Đề kiểm tra học vượt lấy từ chính các bài bị bỏ qua (bài `from` tới `to - 1` của
/// lộ trình), chọn trải đều qua các bài, xáo thứ tự đáp án. Chỉ dùng câu trắc nghiệm và
/// điền chỗ trống. Không có câu nào thì dùng đề dự phòng.
List<Map<String, dynamic>> buildJumpChallenge(
  List<Lesson> track,
  int from,
  int to, {
  int count = kJumpQuestionCount,
  int? seed,
}) {
  final rnd = math.Random(seed ?? DateTime.now().millisecondsSinceEpoch);
  final pool = <Question>[
    for (var k = math.max(0, from); k < to && k < track.length; k++)
      for (final q in track[k].questions)
        if ((q.type == QType.choice || q.type == QType.fill) &&
            q.options.contains(q.answer))
          q,
  ];
  if (pool.isEmpty) return _fallbackJumpQuestions;

  final picked = <Question>[];
  if (pool.length <= count) {
    picked.addAll(pool);
  } else {
    final step = pool.length / count;
    for (var i = 0; i < count; i++) {
      picked.add(pool[(i * step + step / 2).floor()]);
    }
  }
  picked.shuffle(rnd);
  return [
    for (final q in picked)
      {
        'prompt': q.type == QType.fill
            ? 'Complete the sentence: "${q.sentence}"'
            : q.prompt,
        'options': List<String>.of(q.options)..shuffle(rnd),
        'answer': q.answer,
      },
  ];
}

/// Đề dự phòng khi các bài bị bỏ qua không có câu trắc nghiệm nào.
const List<Map<String, dynamic>> _fallbackJumpQuestions = [
    {
      'prompt': 'Choose the correct self-introduction:',
      'options': [
        'Hello, I am a student.',
        'Hello, I are a student.',
        'Hello, I is a student.',
      ],
      'answer': 'Hello, I am a student.',
    },
    {
      'prompt': 'What does "Delicious" mean?',
      'options': ['Ngon', 'Đắt tiền', 'Lạnh lẽo'],
      'answer': 'Ngon',
    },
    {
      'prompt': 'How do you politely order a coffee?',
      'options': [
        'I would like a coffee, please.',
        'Coffee give me now.',
        'I am coffee please.',
      ],
      'answer': 'I would like a coffee, please.',
    },
    {
      'prompt': 'Complete the sentence: "This ___ my family."',
      'options': ['is', 'am', 'are'],
      'answer': 'is',
    },
    {
      'prompt': 'What does "How much is this?" ask about?',
      'options': ['The price', 'The time', 'Directions'],
      'answer': 'The price',
    },
    {
      'prompt': 'What does "Goodbye" mean?',
      'options': ['Tạm biệt', 'Xin chào', 'Cảm ơn'],
      'answer': 'Tạm biệt',
    },
    {
      'prompt': 'Complete the sentence: "Nice ___ meet you!"',
      'options': ['to', 'for', 'at'],
      'answer': 'to',
    },
    {
      'prompt': 'Which word is a color?',
      'options': ['Blue', 'Bread', 'Three'],
      'answer': 'Blue',
    },
];

/// 4. Opens the Jump-Ahead bottom sheet -> 8-question challenge -> Reward popup
Future<JumpAheadRewardResult?> showJumpAheadFlow({
  required BuildContext context,
  required String sectionTitle,
  required int targetLessonIndex,
  required List<Lesson> trackLessons,
  required int fromIndex,
}) async {
  final questions =
      buildJumpChallenge(trackLessons, fromIndex, targetLessonIndex);
  final need = jumpPassMark(questions.length);
  final skipped = math.max(1, targetLessonIndex - fromIndex);
  final rewardXp = jumpRewardXp(skipped);
  const ink = Color(0xFF1B1740);
  const cream = Color(0xFFFFF6E3);
  const paper = Color(0xFFFFFDF7);
  const primary = Color(0xFF6847EE);
  const success = Color(0xFF2EC4A0);
  const warning = Color(0xFFFFC83D);

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      decoration: const BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: ink, width: 3),
          left: BorderSide(color: ink, width: 3),
          right: BorderSide(color: ink, width: 3),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Pip(size: 86, mood: 'cheer'),
          const SizedBox(height: 10),
          Text(
            'Học vượt tới "$sectionTitle"?',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vượt qua bài kiểm tra nhanh ${questions.length} câu (đúng ≥ $need/${questions.length}) để mở khóa $skipped bài phía trước và nhận thưởng học vượt!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF5F5C85),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ink, width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _RewardPill(icon: Icons.bolt_rounded, label: '+$rewardXp XP', color: warning),
                _RewardPill(icon: Icons.favorite_rounded, label: '+1 Tim', color: Color(0xFFFF6B5E)),
                _RewardPill(icon: Icons.emoji_events_rounded, label: 'Huy hiệu', color: success),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: ink, width: 2.5),
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'Bắt đầu kiểm tra học vượt',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Để sau, mình muốn học từng bước',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF5F5C85),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  if (confirmed != true || !context.mounted) return null;

  final passed = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => _JumpAheadChallengeScreen(
          sectionTitle: sectionTitle, questions: questions),
    ),
  );

  if (passed != true || !context.mounted) return null;

  final reward = JumpAheadRewardResult(
    targetLessonIndex: targetLessonIndex,
    rewardXp: rewardXp,
    rewardHearts: 1,
    badgeTitle: 'Fast Learner',
  );

  // Show Jump-Ahead Reward Celebration Dialog
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dCtx) => AlertDialog(
      backgroundColor: warning,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: ink, width: 3),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Pip(size: 100, mood: 'cheer'),
          const SizedBox(height: 8),
          const Text(
            'HOÀN THÀNH HỌC VƯỢT!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Đã mở khóa "$sectionTitle"',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: ink,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: ink, width: 2),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events_rounded, size: 16, color: ink),
                SizedBox(width: 6),
                Text(
                  'Huy hiệu mới: Học nhanh',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ink, width: 2),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'XP NHẬN ĐƯỢC',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF5F5C85),
                        ),
                      ),
                      Text(
                        '+$rewardXp XP',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ink, width: 2),
                  ),
                  child: const Column(
                    children: [
                      Text(
                        'TIM',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF5F5C85),
                        ),
                      ),
                      Text(
                        '+1 Tim',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFF5D4D),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: ink, width: 2.5),
                ),
              ),
              onPressed: () => Navigator.of(dCtx).pop(),
              child: const Text(
                'Nhận thưởng & Tiếp tục',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  return JumpAheadRewardResult(
    targetLessonIndex: targetLessonIndex,
    rewardXp: reward.rewardXp,
    rewardHearts: reward.rewardHearts,
    badgeTitle: reward.badgeTitle,
  );
}

class _RewardPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _RewardPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF1B1740), width: 1.5),
          ),
          child: Icon(icon, size: 14, color: const Color(0xFF1B1740)),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1B1740),
          ),
        ),
      ],
    );
  }
}

class _JumpAheadChallengeScreen extends StatefulWidget {
  final String sectionTitle;
  final List<Map<String, dynamic>> questions;

  const _JumpAheadChallengeScreen(
      {required this.sectionTitle, required this.questions});

  @override
  State<_JumpAheadChallengeScreen> createState() =>
      _JumpAheadChallengeScreenState();
}

class _JumpAheadChallengeScreenState extends State<_JumpAheadChallengeScreen> {
  static const Color kInk = Color(0xFF1B1740);
  static const Color kCream = Color(0xFFFFF6E3);
  static const Color kPaper = Color(0xFFFFFDF7);
  static const Color kPrimary = Color(0xFF6847EE);
  static const Color kSuccess = Color(0xFF2EC4A0);
  static const Color kError = Color(0xFFFF6B5E);

  List<Map<String, dynamic>> get _questions => widget.questions;
  int get _need => jumpPassMark(_questions.length);

  int _idx = 0;
  String? _selected;
  bool _checked = false;
  int _right = 0;

  void _check() {
    if (_selected == null || _checked) return;
    final ok = _selected == _questions[_idx]['answer'];
    if (ok) {
      Fx.right();
    } else {
      Fx.wrong();
    }
    setState(() {
      _checked = true;
      if (ok) _right++;
    });
  }

  void _next() {
    if (_idx + 1 >= _questions.length) {
      final passed = _right >= _need;
      if (!passed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: kInk,
            content: Text(
              'Bạn đúng $_right/${_questions.length} câu (cần ≥ $_need/${_questions.length} để học vượt). Thử lại nhé!',
              style: const TextStyle(fontWeight: FontWeight.w800, color: kCream),
            ),
          ),
        );
      }
      Navigator.of(context).pop(passed);
      return;
    }
    setState(() {
      _idx++;
      _selected = null;
      _checked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _questions[_idx];
    final options = q['options'] as List<String>;
    final answer = q['answer'] as String;
    final isRight = _selected == answer;
    final progress = (_idx + (_checked ? 1 : 0)) / _questions.length;

    return Scaffold(
      backgroundColor: kCream,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded, color: kInk, size: 28),
                  ),
                  Expanded(
                    child: Container(
                      height: 14,
                      decoration: BoxDecoration(
                        color: kPaper,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: kInk, width: 2),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress.clamp(0.0, 1.0),
                            child: Container(color: kSuccess),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$_right/${_questions.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: kPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'HỌC VƯỢT · CÂU ${_idx + 1} / ${_questions.length}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: kPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    q['prompt'] as String,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ...options.map((opt) {
                    final sel = _selected == opt;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onTap: _checked
                            ? null
                            : () => setState(() => _selected = opt),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            color: sel ? kPrimary : kPaper,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: kInk, width: 2.5),
                            boxShadow: const [
                              BoxShadow(color: kInk, offset: Offset(4, 4)),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  opt,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: sel ? Colors.white : kInk,
                                  ),
                                ),
                              ),
                              if (sel)
                                const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: !_checked
                    ? kPaper
                    : isRight
                        ? kSuccess
                        : kError,
                border: const Border(top: BorderSide(color: kInk, width: 2.5)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_checked) ...[
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: kPaper,
                            shape: BoxShape.circle,
                            border: Border.all(color: kInk, width: 2),
                          ),
                          child: Icon(
                            isRight ? Icons.check_rounded : Icons.close_rounded,
                            color: kInk,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isRight ? 'Chính xác!' : 'Chưa đúng lắm',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: kInk,
                                ),
                              ),
                              if (!isRight)
                                Text(
                                  'Đáp án: $answer',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: kInk,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: !_checked ? kPrimary : kPaper,
                      foregroundColor: !_checked ? Colors.white : kInk,
                      disabledBackgroundColor: const Color(0xFFEFE6D0),
                      disabledForegroundColor: const Color(0xFF5F5C85),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: !_checked && _selected == null
                              ? kInk.withValues(alpha: 0.25)
                              : kInk,
                          width: 2.5,
                        ),
                      ),
                    ),
                    onPressed: !_checked
                        ? (_selected == null ? null : _check)
                        : _next,
                    child: Text(
                      !_checked ? 'Kiểm tra' : 'Tiếp tục',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
