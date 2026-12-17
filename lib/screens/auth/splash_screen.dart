import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';

class SplashScreen extends StatelessWidget {
  final VoidCallback onCreate, onLogin;
  const SplashScreen({super.key, required this.onCreate, required this.onLogin});

  @override
  Widget build(BuildContext context) => Container(
        color: C.sky,
        child: Column(children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Pip(size: 170),
                  const SizedBox(height: 24),
                  Text('Streakly',
                      textAlign: TextAlign.center,
                      style: ts(34, w: FontWeight.w800, h: 1.05)),
                  Text('Group 9',
                      style: ts(34, w: FontWeight.w800, c: C.primary)),
                  const SizedBox(height: 12),
                  Text('Speak daily, grow boldly', style: ts(16)),
                ]),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: C.cream,
              border: Border(top: BorderSide(color: C.ink, width: 2.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PopBtn('Bắt đầu ngay →', big: true, onTap: onCreate),
                const SizedBox(height: 12),
                PopBtn('Tôi đã có tài khoản',
                    big: true,
                    color: C.paper,
                    textColor: C.ink,
                    onTap: onLogin),
              ],
            ),
          ),
        ]),
      );
}
