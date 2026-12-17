import 'package:flutter/material.dart';
import '../core/theme.dart';

class PopBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color color, textColor;
  final IconData? icon;
  final bool big;
  const PopBtn(this.label,
      {super.key,
      this.onTap,
      this.color = C.primary,
      this.textColor = Colors.white,
      this.icon,
      this.big = false});

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    final btn = GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: big ? 56 : 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: on
            ? pop(color)
            : pop(const Color(0xFFEFE6D0), shadow: 0).copyWith(
                border: Border.all(
                    color: C.ink.withValues(alpha: .25), width: 2.5)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: on ? textColor : C.soft),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(label,
                  textAlign: TextAlign.center,
                  style: ts(big ? 18 : 16,
                      w: FontWeight.w800, c: on ? textColor : C.soft)),
            ),
          ],
        ),
      ),
    );
    // Trình đọc màn hình: đọc nhãn nút, báo "nút" và trạng thái bị vô hiệu
    return Semantics(
      button: true,
      enabled: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: btn,
    );
  }
}
