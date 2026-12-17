import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../database/database_helper.dart';
import '../../services/account_service.dart';
import '../../services/history_sync_service.dart';
import '../../services/telemetry_service.dart';
import '../../widgets/pop_btn.dart';
import 'privacy_screen.dart';

/// Thẻ "Tài khoản & quyền riêng tư" trong Cài đặt: email và trạng thái xác thực,
/// đổi mật khẩu, bật/tắt thu thập dữ liệu, chính sách quyền riêng tư, xóa tài khoản.
class AccountCard extends StatefulWidget {
  final int userId;

  /// Gọi sau khi tài khoản đã bị xóa (RootScreen quay về màn hình đầu).
  final VoidCallback onAccountDeleted;
  const AccountCard(
      {super.key, required this.userId, required this.onAccountDeleted});

  @override
  State<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<AccountCard> {
  String email = '';
  bool hasCloud = false, verified = false;
  bool telemetry = false, aiLog = true;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final mail = await DatabaseHelper.instance.emailOf(widget.userId);
    final ai = await HistorySyncService.instance.aiLogEnabled();
    if (!mounted) return;
    setState(() {
      email = mail ?? '';
      hasCloud = AccountService.instance.hasCloudSession;
      verified = AccountService.instance.emailVerified;
      telemetry = TelemetryService.instance.enabled;
      aiLog = ai;
    });
  }

  void _snack(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m)));

  Future<void> _sendVerify() async {
    setState(() => busy = true);
    final r = await AccountService.instance.sendVerificationEmail();
    if (!mounted) return;
    setState(() => busy = false);
    _snack(r.message);
  }

  Future<void> _recheck() async {
    setState(() => busy = true);
    final v = await AccountService.instance.refreshEmailVerified();
    if (!mounted) return;
    setState(() {
      busy = false;
      verified = v;
    });
    _snack(v ? 'Email đã được xác thực.' : 'Email chưa được xác thực.');
  }

  Future<void> _changePassword() async {
    final oldC = TextEditingController();
    final newC = TextEditingController();
    var err = '';
    var working = false;
    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Đổi mật khẩu'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: oldC,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mật khẩu hiện tại'),
            ),
            TextField(
              controller: newC,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Mật khẩu mới (tối thiểu 6 ký tự)'),
            ),
            if (err.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Semantics(
                    liveRegion: true,
                    child: Text(err, style: ts(13, c: C.errorDark))),
              ),
          ]),
          actions: [
            TextButton(
                onPressed: working ? null : () => Navigator.of(ctx).pop(false),
                child: const Text('Hủy')),
            FilledButton(
              onPressed: working
                  ? null
                  : () async {
                      setD(() {
                        working = true;
                        err = '';
                      });
                      final r = await AccountService.instance.changePassword(
                        userId: widget.userId,
                        oldPassword: oldC.text,
                        newPassword: newC.text,
                      );
                      if (!ctx.mounted) return;
                      if (r.ok) {
                        Navigator.of(ctx).pop(true);
                      } else {
                        setD(() {
                          working = false;
                          err = r.message;
                        });
                      }
                    },
              child: Text(working ? 'Đang đổi...' : 'Đổi mật khẩu'),
            ),
          ],
        ),
      ),
    );
    if (done == true && mounted) _snack('Đã đổi mật khẩu.');
  }

  Future<void> _deleteAccount() async {
    final pwC = TextEditingController();
    var err = '';
    var working = false;
    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Xóa tài khoản?'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
                'Toàn bộ tiến độ, sổ từ vựng và lịch sử học trên máy này và trên đám mây '
                'sẽ bị xóa vĩnh viễn, không thể khôi phục. Nhập mật khẩu để xác nhận.'),
            const SizedBox(height: 8),
            TextField(
              controller: pwC,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mật khẩu'),
            ),
            if (err.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Semantics(
                    liveRegion: true,
                    child: Text(err, style: ts(13, c: C.errorDark))),
              ),
          ]),
          actions: [
            TextButton(
                onPressed: working ? null : () => Navigator.of(ctx).pop(false),
                child: const Text('Hủy')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: C.errorDark),
              onPressed: working
                  ? null
                  : () async {
                      setD(() {
                        working = true;
                        err = '';
                      });
                      final r = await AccountService.instance.deleteAccount(
                          userId: widget.userId, password: pwC.text);
                      if (!ctx.mounted) return;
                      if (r.ok) {
                        Navigator.of(ctx).pop(true);
                      } else {
                        setD(() {
                          working = false;
                          err = r.message;
                        });
                      }
                    },
              child: Text(working ? 'Đang xóa...' : 'Xóa vĩnh viễn'),
            ),
          ],
        ),
      ),
    );
    if (done == true) widget.onAccountDeleted();
  }

  Widget _switchRow(String title, String sub, bool value, ValueChanged<bool> on) =>
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: ts(14, w: FontWeight.w800)),
              Text(sub, style: ts(12, c: C.soft, w: FontWeight.w500)),
            ]),
          ),
          Switch(value: value, onChanged: on, activeThumbColor: C.success),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final status = !hasCloud
        ? 'Chưa kết nối đám mây'
        : (verified ? 'Email đã xác thực' : 'Email chưa xác thực');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: pop(C.paper, radius: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
            header: true,
            child: Text('Tài khoản & quyền riêng tư',
                style: ts(18, w: FontWeight.w800))),
        const SizedBox(height: 8),
        Text(email.isEmpty ? '—' : email, style: ts(14, w: FontWeight.w600)),
        Text(status,
            style: ts(12,
                w: FontWeight.w700,
                c: hasCloud && verified ? C.successDark : C.soft)),
        const SizedBox(height: 12),
        if (hasCloud && !verified) ...[
          PopBtn('Gửi email xác thực',
              icon: Icons.mark_email_read,
              color: C.warning,
              textColor: C.ink,
              onTap: busy ? null : _sendVerify),
          const SizedBox(height: 8),
          PopBtn('Tôi đã xác thực, kiểm tra lại',
              color: C.paper, textColor: C.ink, onTap: busy ? null : _recheck),
          const SizedBox(height: 8),
        ],
        PopBtn('Đổi mật khẩu',
            icon: Icons.lock_reset,
            color: C.paper,
            textColor: C.ink,
            onTap: _changePassword),
        _switchRow('Báo cáo lỗi & thống kê',
            'Giúp nhóm sửa lỗi. Không gửi tên, email hay nội dung chat.', telemetry,
            (v) async {
          await TelemetryService.instance.setConsent(v);
          if (mounted) setState(() => telemetry = v);
        }),
        _switchRow('Lưu hội thoại AI lên đám mây',
            'Tắt để lịch sử chat với Pip chỉ ở trên máy này.', aiLog, (v) async {
          await HistorySyncService.instance.setAiLogEnabled(v);
          if (mounted) setState(() => aiLog = v);
        }),
        const SizedBox(height: 8),
        PopBtn('Chính sách quyền riêng tư',
            icon: Icons.privacy_tip_outlined,
            color: C.paper,
            textColor: C.ink,
            onTap: () => PrivacyScreen.open(context)),
        const SizedBox(height: 8),
        PopBtn('Xóa tài khoản',
            icon: Icons.delete_forever,
            color: C.paper,
            textColor: C.errorDark,
            onTap: _deleteAccount),
      ]),
    );
  }
}
