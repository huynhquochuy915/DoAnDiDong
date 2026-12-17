import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';

/* ---------- Popup hoàn thành / lên cấp ---------- */

class LevelUpDialog extends StatelessWidget {
  final int xp, level, streak;
  final bool leveledUp;
  final List<String> newBadges; // huy hiệu vừa mở khóa
  const LevelUpDialog(
      {super.key,
      required this.xp,
      required this.level,
      required this.streak,
      required this.leveledUp,
      this.newBadges = const []});

  Widget _stat(String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: pop(C.paper, shadow: 2, border: 2),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: ts(12, w: FontWeight.w800, c: C.soft)),
            Text(value, style: ts(26, w: FontWeight.w800)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          decoration: pop(C.warning, radius: 32, shadow: 6),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Pip(size: 130, mood: 'cheer'),
            const SizedBox(height: 8),
            Text(leveledUp ? 'LÊN CẤP MỚI!' : 'HOÀN THÀNH BÀI HỌC',
                style: ts(14, w: FontWeight.w800)),
            Text(leveledUp ? 'Cấp $level' : 'Làm tốt lắm!',
                style: ts(40, w: FontWeight.w800, h: 1.1)),
            const SizedBox(height: 8),
            Text(
                leveledUp
                    ? 'Bạn đã đạt cấp độ mới! Tiếp tục giữ vững phong độ nhé.'
                    : 'Duy trì chuỗi học mỗi ngày để lên cấp nhanh hơn.',
                textAlign: TextAlign.center,
                style: ts(15)),
            if (newBadges.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                for (final b in newBadges)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: pop(C.paper, radius: 99, shadow: 2, border: 2),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.emoji_events, size: 16),
                      const SizedBox(width: 6),
                      Text('Huy hiệu mới: $b', style: ts(13, w: FontWeight.w800)),
                    ]),
                  ),
              ]),
            ],
            const SizedBox(height: 20),
            Row(children: [
              _stat('XP NHẬN ĐƯỢC', '+$xp'),
              const SizedBox(width: 12),
              _stat('CHUỖI NGÀY', '$streak ngày'),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                  child: PopBtn('Tiếp tục', big: true, onTap: () => Navigator.pop(context))),
            ]),
          ])),
        ),
      );
}
