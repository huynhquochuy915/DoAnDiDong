import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/app_state.dart';
import '../../widgets/pip.dart';
import '../../widgets/segmented.dart';
import 'analytics_tab.dart';
import 'notebook_tab.dart';
import 'settings_tab.dart';

/// Tab Profile: thông tin cá nhân + 4 mục (Vocab, Stats, Goals, Settings)
class ProfileScreen extends StatefulWidget {
  final AppState s;
  final int lvl;
  final bool focusVocab; // true: mở từ thẻ Review ở trang chủ, tự cuộn tới sổ từ vựng
  final bool offline;
  final ValueChanged<bool> onOffline;
  final VoidCallback onPreview, onLogout, onCardsChanged, onCardReviewed;
  final VoidCallback onAccountDeleted;
  final void Function(String name, String goal, int minutes) onSaveProfile;
  final Future<bool> Function(bool on, int hour, int minute) onReminder;
  final Future<bool> Function() onTestReminder;
  const ProfileScreen({
    super.key,
    this.focusVocab = false,
    required this.s,
    required this.lvl,
    required this.offline,
    required this.onOffline,
    required this.onPreview,
    required this.onLogout,
    required this.onAccountDeleted,
    required this.onCardsChanged,
    required this.onCardReviewed,
    required this.onSaveProfile,
    required this.onReminder,
    required this.onTestReminder,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String tab = 'notebook';
  final _tabsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.focusVocab) {
      // sau khi vẽ xong thì cuộn để thanh Vocab / Stats / Goals và thẻ ôn nằm ngay trên màn hình
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _tabsKey.currentContext;
        if (c != null) {
          Scrollable.ensureVisible(c,
              duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      });
    }
  }

  Widget _chip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: pop(C.paper, radius: 99, shadow: 2, border: 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12),
          const SizedBox(width: 4),
          Text(text, style: ts(12, w: FontWeight.w800)),
        ]),
      );

  Widget _stat(IconData icon, Color color, String v, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: pop(C.paper, radius: 12, shadow: 2, border: 2),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 4),
              Text(v, style: ts(18, w: FontWeight.w800)),
            ]),
            Text(label, style: ts(11, c: C.soft)),
          ]),
        ),
      );

  String _levelVi(String lv) =>
      lv == 'Beginner' ? 'Mới bắt đầu' : (lv == 'Elementary' ? 'Sơ cấp' : lv);

  String _goalVi(String g) =>
      g == 'Travel' ? 'Du lịch' : (g == 'Career' ? 'Công việc' : (g == 'School' ? 'Học tập' : g));

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final s = w.s;
    return ListView(children: [
      Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        decoration: const BoxDecoration(
          color: C.bubble,
          border: Border(bottom: BorderSide(color: C.ink, width: 2.5)),
        ),
        child: Column(children: [
          Row(children: [
            Container(
              width: 80,
              height: 80,
              decoration: pop(C.warning, circle: true),
              child: const Center(child: Pip(size: 66)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(24, w: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${_levelVi(s.prefs.level)} · Cấp ${w.lvl}', style: ts(14)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, children: [
                  _chip(Icons.my_location, _goalVi(s.prefs.goal)),
                  _chip(Icons.shield, 'Giải Đồng'),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            _stat(Icons.local_fire_department, C.coral, '${s.streak}', 'Chuỗi ngày'),
            const SizedBox(width: 8),
            _stat(Icons.bolt, C.warning, '${s.xp}', 'Tổng XP'),
            const SizedBox(width: 8),
            _stat(Icons.diamond, C.sky, '${s.prefs.minutes}p', 'Mục tiêu'),
          ]),
        ]),
      ),
      Padding(
        key: _tabsKey,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Segmented<String>(
          value: tab,
          options: const {
            'notebook': 'Từ vựng',
            'analytics': 'Thống kê',
            'settings': 'Cài đặt',
          },
          onChanged: (v) => setState(() => tab = v),
        ),
      ),
      if (tab == 'notebook')
        NotebookTab(
            cards: s.cards, onChanged: w.onCardsChanged, onReviewed: w.onCardReviewed),
      if (tab == 'analytics')
        AnalyticsTab(userId: s.userId, minutes: s.prefs.minutes),
      if (tab == 'settings')
        SettingsTab(
          name: s.name,
          goal: s.prefs.goal,
          minutes: s.prefs.minutes,
          offline: w.offline,
          onOffline: w.onOffline,
          onPreview: w.onPreview,
          onLogout: w.onLogout,
          onSaveProfile: w.onSaveProfile,
          reminderOn: s.reminderOn,
          reminderHour: s.reminderHour,
          reminderMinute: s.reminderMinute,
          onReminder: w.onReminder,
          onTestReminder: w.onTestReminder,
          userId: s.userId,
          onAccountDeleted: w.onAccountDeleted,
        ),
    ]);
  }
}
