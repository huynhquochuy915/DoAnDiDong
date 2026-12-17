import 'package:flutter/material.dart';
import '../core/theme.dart';

class ProgressBar extends StatelessWidget {
  final double value; // 0..100
  final Color color;
  const ProgressBar(this.value, {super.key, this.color = C.success});

  @override
  Widget build(BuildContext context) => Container(
        height: 16,
        decoration: BoxDecoration(
          color: C.paper,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: C.ink, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (value / 100).clamp(0.0, 1.0),
              heightFactor: 1,
              child: Container(color: color),
            ),
          ),
        ),
      );
}
