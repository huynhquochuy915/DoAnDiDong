import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';
import 'forgot_password_dialog.dart';

/* ---------- Đăng nhập / Đăng ký ---------- */

class AuthScreen extends StatefulWidget {
  /// true: mở ở chế độ đăng ký, false: đăng nhập (người dùng có thể chuyển qua lại)
  final bool signup;

  /// Gửi dữ liệu đã hợp lệ lên RootScreen. Trả về null nếu thành công
  /// (màn hình tự đóng), hoặc thông báo lỗi (email trùng, sai mật khẩu...).
  final Future<String?> Function(
      bool signup, String name, String email, String password) onSubmit;

  const AuthScreen({super.key, required this.signup, required this.onSubmit});

  @override
  State<AuthScreen> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final pw = TextEditingController();
  late bool su = widget.signup;
  String err = '';
  bool show = false, busy = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pw.dispose();
    super.dispose();
  }

  String? _vName(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Hãy cho Pip biết tên của bạn.' : null;

  String? _vEmail(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Vui lòng nhập địa chỉ email.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
      return 'Nhập email hợp lệ, ví dụ ten@example.com.';
    }
    return null;
  }

  String? _vPw(String? v) {
    final t = v ?? '';
    if (t.isEmpty) return 'Vui lòng nhập mật khẩu.';
    if (su && t.length < 6) return 'Mật khẩu cần tối thiểu 6 ký tự.';
    return null;
  }

  Future<void> submit() async {
    if (busy) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      err = '';
    });
    final e = await widget.onSubmit(su, name.text.trim(), email.text.trim(), pw.text);
    if (!mounted) return;
    if (e == null) {
      Navigator.of(context).pop(); // thành công: đóng màn hình đăng nhập
      return;
    }
    setState(() {
      busy = false;
      err = e;
    });
  }

  Widget _field(String label, TextEditingController c, String hint,
      String? Function(String?) validator,
      {bool isPw = false, TextInputType? kb}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(),
            style: ts(12, w: FontWeight.w800, c: C.soft)),
        const SizedBox(height: 4),
        Container(
          decoration: pop(C.paper, radius: 12, shadow: 2, border: 2),
          child: Row(children: [
            Expanded(
              child: TextFormField(
                controller: c,
                obscureText: isPw && !show,
                keyboardType: kb,
                validator: validator,
                style: ts(16, w: FontWeight.w500),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  hintText: hint,
                  errorStyle: ts(12, w: FontWeight.w600, c: C.errorDark),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 14),
                ),
              ),
            ),
            if (isPw)
              IconButton(
                icon: Icon(show ? Icons.visibility_off : Icons.visibility,
                    color: C.soft),
                onPressed: () => setState(() => show = !show),
              ),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          decoration: const BoxDecoration(
            color: C.sky,
            border: Border(bottom: BorderSide(color: C.ink, width: 2.5)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(
              button: true,
              label: 'Quay lại',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: pop(C.paper, circle: true, shadow: 2, border: 2),
                  child: const Icon(Icons.arrow_back),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Pip(size: 84),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(su ? 'Tạo tài khoản mới' : 'Chào mừng trở lại!',
                      style: ts(24, w: FontWeight.w800, h: 1.1)),
                  Text(appName, style: ts(13)),
                ]),
              ),
            ]),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: pop(C.paper, radius: 24),
              child: Form(
                key: _form,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(children: [
                if (su) _field('Tên của bạn', name, 'Nhập tên hiển thị', _vName),
                _field('Email', email, 'english@example.com', _vEmail,
                    kb: TextInputType.emailAddress),
                _field('Mật khẩu', pw, 'Ít nhất 6 ký tự', _vPw,
                    isPw: true),
                if (err.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: C.error.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(err, style: ts(14, c: C.errorDark)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            PopBtn(su ? 'Tạo tài khoản →' : 'Đăng nhập →',
                big: true, onTap: busy ? null : submit),
            if (!su)
              TextButton(
                onPressed: busy
                    ? null
                    : () => showForgotPasswordDialog(context,
                        initialEmail: email.text.trim()),
                child: Text('Quên mật khẩu?',
                    style: ts(14, c: C.primary, w: FontWeight.w700)
                        .copyWith(decoration: TextDecoration.underline)),
              ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                        su = !su;
                        err = '';
                      }),
              child: Text(
                  su ? 'Tôi đã có tài khoản' : 'Tôi chưa có tài khoản',
                  style: ts(14, c: C.ink).copyWith(
                      decoration: TextDecoration.underline)),
            ),
          ]),
        ),
      ]),
    );
  }
}
