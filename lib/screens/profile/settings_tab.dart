import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/pop_btn.dart';
import '../../widgets/segmented.dart';
import 'account_card.dart';

/// Cài đặt: sửa hồ sơ, nhắc học hằng ngày, giả lập ngoại tuyến, xem popup lên cấp, đăng xuất
class SettingsTab extends StatelessWidget {
  final String name, goal;
  final int minutes;
  final bool offline;
  final ValueChanged<bool> onOffline;
  final VoidCallback onPreview, onLogout;
  final void Function(String name, String goal, int minutes) onSaveProfile;
  final bool reminderOn;
  final int reminderHour, reminderMinute;
  final Future<bool> Function(bool on, int hour, int minute) onReminder;
  final Future<bool> Function() onTestReminder;
  final int userId;
  final VoidCallback onAccountDeleted;
  const SettingsTab({
    super.key,
    required this.userId,
    required this.onAccountDeleted,
    required this.name,
    required this.goal,
    required this.minutes,
    required this.offline,
    required this.onOffline,
    required this.onPreview,
    required this.onLogout,
    required this.onSaveProfile,
    required this.reminderOn,
    required this.reminderHour,
    required this.reminderMinute,
    required this.onReminder,
    required this.onTestReminder,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _EditProfileCard(
              name: name, goal: goal, minutes: minutes, onSave: onSaveProfile),
          const SizedBox(height: 16),
          _ReminderCard(
              on: reminderOn,
              hour: reminderHour,
              minute: reminderMinute,
              onChange: onReminder,
              onTest: onTestReminder),
          const SizedBox(height: 16),
          AccountCard(userId: userId, onAccountDeleted: onAccountDeleted),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: pop(C.paper, shadow: 2, border: 2),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Giả lập ngoại tuyến', style: ts(16, w: FontWeight.w800)),
                  Text('Xem trước trạng thái khi mất kết nối mạng',
                      style: ts(12, c: C.soft, w: FontWeight.w500)),
                ]),
              ),
              Switch(value: offline, onChanged: onOffline, activeThumbColor: C.success),
            ]),
          ),
          const SizedBox(height: 12),
          PopBtn('Xem thử thông báo lên cấp',
              icon: Icons.auto_awesome,
              color: C.warning,
              textColor: C.ink,
              onTap: onPreview),
          const SizedBox(height: 12),
          PopBtn('Đăng xuất',
              icon: Icons.logout, color: C.paper, textColor: C.errorDark, onTap: onLogout),
        ]),
      );
}

/// Thẻ chỉnh sửa hồ sơ: tên, mục tiêu học, thời gian học mỗi ngày
class _EditProfileCard extends StatefulWidget {
  final String name, goal;
  final int minutes;
  final void Function(String name, String goal, int minutes) onSave;
  const _EditProfileCard(
      {required this.name,
      required this.goal,
      required this.minutes,
      required this.onSave});

  @override
  State<_EditProfileCard> createState() => _EditProfileCardState();
}

class _EditProfileCardState extends State<_EditProfileCard> {
  late final TextEditingController nameC = TextEditingController(text: widget.name);
  late String goal = widget.goal;
  late int minutes = widget.minutes;

  @override
  void dispose() {
    nameC.dispose();
    super.dispose();
  }

  void save() {
    final n = nameC.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (n.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Tên không được để trống')));
      return;
    }
    FocusScope.of(context).unfocus();
    widget.onSave(n, goal, minutes);
    messenger.showSnackBar(const SnackBar(content: Text('Đã lưu thay đổi hồ sơ')));
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(t, style: ts(12, w: FontWeight.w800, c: C.soft)),
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: pop(C.paper, radius: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Chỉnh sửa hồ sơ', style: ts(18, w: FontWeight.w800)),
          _label('TÊN CỦA BẠN'),
          Container(
            decoration: pop(Colors.white, radius: 12, shadow: 2, border: 2),
            child: TextField(
              controller: nameC,
              style: ts(16, w: FontWeight.w500),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Nhập tên của bạn',
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ),
          _label('MỤC TIÊU HỌC TẬP'),
          Segmented<String>(
            value: goal,
            options: const {'Travel': 'Du lịch', 'Career': 'Công việc', 'School': 'Học tập'},
            onChanged: (v) => setState(() => goal = v),
          ),
          _label('THỜI GIAN MỖI NGÀY'),
          Segmented<int>(
            value: minutes,
            options: const {5: '5 phút', 10: '10 phút', 15: '15 phút'},
            onChanged: (v) => setState(() => minutes = v),
          ),
          const SizedBox(height: 16),
          PopBtn('Lưu thay đổi', color: C.success, textColor: C.ink, onTap: save),
        ]),
      );
}

/// Nhắc học hằng ngày: bật/tắt, chọn giờ (Time Picker), thử thông báo ngay
class _ReminderCard extends StatelessWidget {
  final bool on;
  final int hour, minute;
  final Future<bool> Function(bool on, int hour, int minute) onChange;
  final Future<bool> Function() onTest;
  const _ReminderCard(
      {required this.on,
      required this.hour,
      required this.minute,
      required this.onChange,
      required this.onTest});

  String get _time =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  void _blocked(BuildContext context) => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Thông báo đang bị chặn. Hãy cấp quyền thông báo cho ứng dụng trong Cài đặt.'),
        ),
      );

  Future<void> _toggle(BuildContext context, bool v) async {
    final ok = await onChange(v, hour, minute);
    if (!ok && context.mounted) _blocked(context);
  }

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: hour, minute: minute));
    if (picked == null) return;
    final ok = await onChange(on, picked.hour, picked.minute);
    if (!ok && context.mounted) _blocked(context);
  }

  Future<void> _test(BuildContext context) async {
    final ok = await onTest();
    if (!ok && context.mounted) _blocked(context);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: pop(C.paper, radius: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Nhắc học hằng ngày', style: ts(18, w: FontWeight.w800)),
                Text(on ? 'Pip sẽ nhắc bạn học mỗi ngày lúc $_time' : 'Nhận lời nhắc để giữ chuỗi ngày học',
                    style: ts(12, c: C.soft, w: FontWeight.w500)),
              ]),
            ),
            Switch(value: on, onChanged: (v) => _toggle(context, v), activeThumbColor: C.success),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: PopBtn('Giờ $_time',
                  icon: Icons.access_time,
                  color: C.paper,
                  textColor: C.ink,
                  onTap: () => _pickTime(context)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PopBtn('Thử ngay',
                  icon: Icons.notifications_active,
                  color: C.warning,
                  textColor: C.ink,
                  onTap: () => _test(context)),
            ),
          ]),
        ]),
      );
}
