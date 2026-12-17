import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Khung "điện thoại" dùng chung (rộng tối đa 420, nền kem) cho màn hình gốc
/// và cho các màn hình mở bằng Navigator.push, để chạy trên Chrome vẫn đồng nhất.
class PhoneFrame extends StatelessWidget {
  final Widget child;
  const PhoneFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.warning.withValues(alpha: .6),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(color: C.cream, child: child),
            ),
          ),
        ),
      );
}
