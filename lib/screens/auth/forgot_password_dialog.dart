import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/account_service.dart';

/// Hộp thoại "Quên mật khẩu": nhập email, Firebase gửi liên kết đặt lại mật khẩu.
Future<void> showForgotPasswordDialog(BuildContext context,
    {String initialEmail = ''}) async {
  final emailC = TextEditingController(text: initialEmail);
  var busy = false;
  var message = '';
  var ok = false;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Quên mật khẩu?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
              'Nhập email đã đăng ký. Chúng tôi sẽ gửi liên kết để đặt lại mật khẩu.'),
          const SizedBox(height: 12),
          TextField(
            controller: emailC,
            keyboardType: TextInputType.emailAddress,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          if (message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(
                liveRegion: true,
                child: Text(message,
                    style: ts(13, c: ok ? C.successDark : C.errorDark)),
              ),
            ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(ok ? 'Đóng' : 'Hủy')),
          if (!ok)
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setD(() {
                        busy = true;
                        message = '';
                      });
                      final r = await AccountService.instance
                          .sendPasswordReset(emailC.text);
                      if (!ctx.mounted) return;
                      setD(() {
                        busy = false;
                        ok = r.ok;
                        message = r.message;
                      });
                    },
              child: Text(busy ? 'Đang gửi...' : 'Gửi liên kết'),
            ),
        ],
      ),
    ),
  );
}
