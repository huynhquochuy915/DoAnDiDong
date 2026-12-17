import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'pip.dart';

class StatsBar extends StatelessWidget {
  final int streak, hearts, xp;
  const StatsBar(
      {super.key,
      required this.streak,
      required this.hearts,
      required this.xp});

  Widget _pill(IconData icon, Color color, String text, String label) => Semantics(
      label: '$label: $text',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(left: 6),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: pop(C.paper, radius: 99, shadow: 2, border: 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 4),
          Text(text, style: ts(15, w: FontWeight.w800)),
        ]),
      ));

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          color: C.paper,
          border: Border(bottom: BorderSide(color: C.ink, width: 2.5)),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: C.warning,
              shape: BoxShape.circle,
              border: Border.all(color: C.ink, width: 2),
            ),
            child: const Center(child: Pip(size: 32)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Streakly\nGroup 9',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ts(11, w: FontWeight.w800, h: 1.2)),
          ),
          _pill(Icons.local_fire_department, C.coral, '$streak', 'Chuỗi ngày học'),
          _pill(Icons.favorite, C.coral, '$hearts', 'Số tim'),
          _pill(Icons.bolt, C.warning, '$xp', 'Điểm XP'),
        ]),
      );
}
