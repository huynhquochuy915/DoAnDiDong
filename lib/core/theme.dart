import 'package:flutter/material.dart';

const appName = 'Streakly · Group 9';

class C {
  static const ink = Color(0xFF1B1740);
  static const cream = Color(0xFFFFF6E3);
  static const paper = Color(0xFFFFFDF7);
  static const soft = Color(0xFF5F5C85);
  static const primary = Color(0xFF6847EE);
  static const success = Color(0xFF2EC4A0);
  static const successDark = Color(0xFF0B7A60);
  static const error = Color(0xFFFF6B5E);
  static const errorDark = Color(0xFFC22318);
  static const warning = Color(0xFFFFC83D);
  static const coral = Color(0xFFFF5D4D);
  static const grape = Color(0xFF7A5CFF);
  static const bubble = Color(0xFFFF9EC7);
  static const sky = Color(0xFF4CC3FF);
  static const locked = Color(0xFFE9DFC8);
}

TextStyle ts(double size,
        {FontWeight w = FontWeight.w700, Color c = C.ink, double? h}) =>
    TextStyle(fontSize: size, fontWeight: w, color: c, height: h);

/// Kiểu "pop": viền đậm + bóng cứng (phong cách Memphis trong thiết kế Figma)
BoxDecoration pop(Color color,
        {double radius = 16,
        double shadow = 4,
        double border = 2.5,
        bool circle = false}) =>
    BoxDecoration(
      color: color,
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : BorderRadius.circular(radius),
      border: Border.all(color: C.ink, width: border),
      boxShadow: shadow == 0
          ? null
          : [BoxShadow(color: C.ink, offset: Offset(shadow, shadow))],
    );
