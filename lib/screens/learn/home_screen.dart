import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/learning_tracks.dart';
import '../../models/lesson.dart';
import 'jump_ahead_widgets.dart';

/* ---------- Learning Roadmap ---------- */

const _xs = [50.0, 72.0, 80.0, 62.0, 34.0, 20.0, 32.0, 58.0];
const _gap = 134.0;
const _top = 76.0;
const _sectionDividerExtra = 52.0;

/// Mỗi phần có cùng số bài; mốc "Học vượt" nằm ở đầu mỗi phần (trừ phần 1).
const _sectionSize = 5;

/// Phần cuối ít hơn số này thì gộp vào phần trước (tránh phần chỉ có 1-2 bài).
const _minSectionTail = 3;

class HomeScreen extends StatefulWidget {
  final int done;
  final String goal; // mục tiêu học: quyết định lộ trình (Travel/Career/School)
  final bool offline;
  final ValueChanged<int> onStart;
  final int dueCount;
  final VoidCallback onReview;
  final VoidCallback onFinalTest;
  final void Function(int targetIndex, int bonusXp, int bonusHearts)?
      onJumpAhead;

  const HomeScreen({
    super.key,
    required this.done,
    this.goal = 'Travel',
    required this.offline,
    required this.onStart,
    required this.dueCount,
    required this.onReview,
    required this.onFinalTest,
    this.onJumpAhead,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Các bài của lộ trình theo mục tiêu đang chọn.
  List<Lesson> get _lessons => trackLessons(widget.goal);

  String _sectionName(int i) {
    final names = trackFor(widget.goal).sectionNames;
    return i < names.length ? names[i] : 'Chủ đề mở rộng';
  }

  /// Chỉ số bài đầu của phần 2, 3, 4... (chia đều theo [_sectionSize]).
  List<int> get _boundaries => [
        for (var b = _sectionSize;
            _lessons.length - b >= _minSectionTail;
            b += _sectionSize)
          b,
      ];

  /// Mốc học vượt: chỉ số bài đầu phần -> tên phần.
  Map<int, String> get _jumpSections {
    final bs = _boundaries;
    return {
      for (var k = 0; k < bs.length; k++)
        bs[k]: 'Phần ${k + 2} · ${_sectionName(k + 1)}',
    };
  }

  /// Phần (bắt đầu từ 0) chứa bài thứ [i].
  int _sectionOf(int i) => _boundaries.where((b) => i >= b).length;

  int _localUnlockedUntil = 0;

  int get _effectiveDone => math.max(widget.done, _localUnlockedUntil);

  double _yForIndex(int i) {
    var extra = 0.0;
    for (final idx in _boundaries) {
      if (i >= idx) extra += _sectionDividerExtra;
    }
    return _top + _gap * i + extra;
  }

  Future<void> _handleJumpAheadAt(int targetIdx, String sectionName) async {
    final targetTitle =
        _lessons.length > targetIdx ? _lessons[targetIdx].title : 'Unit';
    final reward = await showJumpAheadFlow(
      context: context,
      sectionTitle: '$sectionName ($targetTitle)',
      targetLessonIndex: targetIdx,
      trackLessons: _lessons,
      fromIndex: math.min(_effectiveDone, targetIdx),
    );
    if (reward == null || !mounted) return;

    setState(() {
      _localUnlockedUntil =
          math.max(_localUnlockedUntil, reward.targetLessonIndex);
    });
    widget.onJumpAhead?.call(
      reward.targetLessonIndex,
      reward.rewardXp,
      reward.rewardHearts,
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveDone = _effectiveDone;
    final activeDividers = _jumpSections.entries.toList();
    final currentSection =
        _sectionOf(math.min(effectiveDone, _lessons.length - 1));
    final height = _top * 2 +
        _gap * (_lessons.length - 1) +
        _sectionDividerExtra * activeDividers.length;

    return ListView(children: [
      if (widget.offline)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: const BoxDecoration(
            color: C.warning,
            border: Border(bottom: BorderSide(color: C.ink, width: 2.5)),
          ),
          child: Row(children: [
            const Icon(Icons.wifi_off, size: 18),
            const SizedBox(width: 8),
            Text('Chế độ ngoại tuyến · chỉ học bài đã tải', style: ts(14)),
          ]),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: pop(C.primary),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PHẦN ${currentSection + 1}',
                        style: ts(12, w: FontWeight.w800, c: Colors.white)),
                    Text(_sectionName(currentSection),
                        style: ts(20,
                            w: FontWeight.w800, c: Colors.white, h: 1.15)),
                  ]),
            ),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white54, width: 2),
              ),
              child: const Icon(Icons.menu_book, color: Colors.white),
            ),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        child: GestureDetector(
          onTap: widget.onReview,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: pop(widget.dueCount > 0 ? C.warning : C.paper,
                radius: 16, shadow: 3),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: pop(C.paper, radius: 12, shadow: 0, border: 2),
                child: const Icon(Icons.style, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          widget.dueCount > 0
                              ? '${widget.dueCount} từ cần ôn tập'
                              : 'Bạn đã ôn xong hết!',
                          style: ts(16, w: FontWeight.w800)),
                      Text(
                          widget.dueCount > 0
                              ? 'Ôn tập nhanh bằng thẻ Flashcard'
                              : 'Các từ tiếp theo đã được lên lịch sẵn',
                          style: ts(12, w: FontWeight.w500)),
                    ]),
              ),
              const Icon(Icons.chevron_right),
            ]),
          ),
        ),
      ),
      _testCard(context, effectiveDone),
      LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final pts = [
          for (var i = 0; i < _lessons.length; i++)
            Offset(_xs[i % _xs.length] / 100 * w, _yForIndex(i))
        ];

        return SizedBox(
          height: height,
          child: Stack(children: [
            CustomPaint(
              size: Size(w, height),
              painter: _RoadPainter(pts, effectiveDone),
            ),
            for (final sec in activeDividers)
              Positioned(
                left: 0,
                right: 0,
                top: (pts[sec.key - 1].dy + pts[sec.key].dy) / 2 - 22,
                child: PathTopicDivider(title: sec.value),
              ),
            for (var i = 0; i < _lessons.length; i++)
              _node(context, i, pts[i], effectiveDone),
          ]),
        );
      }),
    ]);
  }

  Widget _testCard(BuildContext context, int effectiveDone) {
    final unlocked = effectiveDone >= _lessons.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: GestureDetector(
        onTap: () {
          if (unlocked) {
            widget.onFinalTest();
          } else {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                  duration: const Duration(milliseconds: 1800),
                  content: Text(
                      'Hoàn thành tất cả ${_lessons.length} bài học để mở bài kiểm tra cuối khóa')));
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: pop(unlocked ? C.grape : C.locked, radius: 16, shadow: 3),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: pop(C.paper, radius: 12, shadow: 0, border: 2),
              child: Icon(unlocked ? Icons.quiz : Icons.lock, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bài kiểm tra cuối khóa',
                        style: ts(16,
                            w: FontWeight.w800,
                            c: unlocked ? Colors.white : C.soft)),
                    Text(
                        unlocked
                            ? '20 câu hỏi · xem đánh giá trình độ'
                            : 'Mở khóa sau khi học hết · $effectiveDone/${_lessons.length} bài',
                        style: ts(12,
                            w: FontWeight.w500,
                            c: unlocked ? Colors.white : C.soft)),
                  ]),
            ),
            Icon(Icons.chevron_right, color: unlocked ? Colors.white : C.soft),
          ]),
        ),
      ),
    );
  }

  Widget _node(BuildContext context, int i, Offset p, int effectiveDone) {
    final sectionTitle = _jumpSections[i];
    if (sectionTitle != null && effectiveDone < i) {
      return Positioned(
        left: p.dx - 64,
        top: p.dy - 82,
        width: 128,
        child: JumpAheadNodeButton(
          targetLabel: _lessons[i].title,
          onTap: () => _handleJumpAheadAt(i, sectionTitle),
        ),
      );
    }

    final state = i < effectiveDone
        ? 'done'
        : (i == effectiveDone ? 'current' : 'locked');
    final size = state == 'current' ? 92.0 : 76.0;
    final tone = state == 'done'
        ? C.success
        : (state == 'current' ? C.warning : C.locked);
    final last = i == _lessons.length - 1;
    final icon = last
        ? Icons.emoji_events
        : state == 'done'
            ? Icons.check
            : state == 'current'
                ? Icons.star
                : Icons.lock;

    return Stack(children: [
      if (state == 'current')
        Positioned(
          left: p.dx - 44,
          top: p.dy - size / 2 - 38,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
                color: C.ink, borderRadius: BorderRadius.circular(12)),
            child: Text('BẮT ĐẦU', style: ts(13, w: FontWeight.w800, c: C.cream)),
          ),
        ),
      Positioned(
        left: p.dx - 50,
        top: p.dy - size / 2,
        width: 100,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTap: () {
              if (i <= effectiveDone) {
                widget.onStart(i);
              } else {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(
                      duration: Duration(milliseconds: 1500),
                      content: Text('Hoàn thành các bài trước để mở khóa')));
              }
            },
            child: Container(
              width: size,
              height: size,
              decoration: pop(tone, circle: true),
              child: Icon(icon,
                  size: state == 'current' ? 38 : 30,
                  color: state == 'locked' ? C.soft : C.ink),
            ),
          ),
          const SizedBox(height: 8),
          Text(_lessons[i].title, style: ts(13, w: FontWeight.w800)),
        ]),
      ),
    ]);
  }
}

class _RoadPainter extends CustomPainter {
  final List<Offset> pts;
  final int done;
  _RoadPainter(this.pts, this.done);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i], b = pts[i + 1];
      final dy = b.dy - a.dy;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, a.dy + dy / 2, b.dx, b.dy - dy / 2, b.dx, b.dy);
      Paint stroke(double w, Color c) => Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = c;
      canvas.drawPath(path, stroke(16, C.ink));
      canvas.drawPath(
          path, stroke(9, i < done ? C.success : const Color(0xFFF1E6CC)));
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.done != done || old.pts != pts;
}
