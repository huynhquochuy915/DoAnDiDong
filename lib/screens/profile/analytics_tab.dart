import 'dart:math';

import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../database/database_helper.dart';
import '../../models/app_state.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/segmented.dart';
import 'daily_compare_card.dart';
import 'test_history_card.dart';

/* ---------- Thống kê ---------- */

/// Số liệu thật đọc từ SQLite (LichSuBaiHoc, LichSuTraLoi, LichSuLuyenNoi)
class _Data {
  final List<String> weekL, monthL;
  final List<int> weekV, monthV; // phút học
  final Map<String, int> skills; // kỹ năng chưa có dữ liệu thì không có trong map
  const _Data(this.weekL, this.weekV, this.monthL, this.monthV, this.skills);
}

class AnalyticsTab extends StatefulWidget {
  final int userId, minutes;
  const AnalyticsTab({super.key, required this.userId, required this.minutes});
  @override
  State<AnalyticsTab> createState() => _AnalyticsState();
}

class _AnalyticsState extends State<AnalyticsTab> {
  String range = 'week';
  int? sel;
  late final Future<_Data> _future = _load();

  static const _dayNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const _skillNames = ['Reading', 'Listening', 'Speaking', 'Writing'];

  static String _skillVi(String k) {
    switch (k) {
      case 'Reading':
        return 'Đọc';
      case 'Listening':
        return 'Nghe';
      case 'Speaking':
        return 'Nói';
      case 'Writing':
        return 'Viết';
      default:
        return k;
    }
  }

  /// Đổi số giây học thành phút (làm tròn, có học thì tối thiểu 1 phút)
  static int _minutes(int seconds) =>
      seconds <= 0 ? 0 : max(1, (seconds / 60).round());

  Future<_Data> _load() async {
    final weekL = <String>[], monthL = ['Tuần 1', 'Tuần 2', 'Tuần 3', 'Tuần 4'];
    final weekV = <int>[], monthV = <int>[0, 0, 0, 0];
    var skills = <String, int>{};
    try {
      final db = DatabaseHelper.instance;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final start = today.subtract(const Duration(days: 27)); // 4 tuần gần nhất
      final secs = await db.secondsByDay(widget.userId, AppState.dayOf(start));
      skills = await db.skillPercent(widget.userId);

      // 7 ngày gần nhất (cũ -> mới)
      for (var k = 6; k >= 0; k--) {
        final day = today.subtract(Duration(days: k));
        weekL.add(_dayNames[day.weekday - 1]);
        weekV.add(_minutes(secs[AppState.dayOf(day)] ?? 0));
      }
      // 4 tuần gần nhất (mỗi tuần 7 ngày)
      for (var w = 0; w < 4; w++) {
        var sum = 0;
        for (var k = 0; k < 7; k++) {
          sum += secs[AppState.dayOf(start.add(Duration(days: w * 7 + k)))] ?? 0;
        }
        monthV[w] = _minutes(sum);
      }
    } catch (_) {
      // lỗi đọc DB: hiện biểu đồ trống thay vì làm hỏng màn hình
      weekL
        ..clear()
        ..addAll(_dayNames);
      weekV
        ..clear()
        ..addAll(List.filled(7, 0));
    }
    return _Data(weekL, weekV, monthL, monthV, skills);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Data>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _content(snap.data!);
        },
      );

  Widget _content(_Data d) {
    final labels = range == 'week' ? d.weekL : d.monthL;
    final values = range == 'week' ? d.weekV : d.monthV;
    final total = values.fold<int>(0, (a, b) => a + b);
    final goal = range == 'week' ? widget.minutes : widget.minutes * 7;
    final mx = values.fold<int>(goal, (a, b) => a > b ? a : b) * 1.15;
    final best = total == 0
        ? -1
        : values.indexOf(values.fold<int>(0, (a, b) => a > b ? a : b));

    final have = {
      for (final k in _skillNames)
        if (d.skills.containsKey(k)) k: d.skills[k]!
    };
    var strong = '—', weak = '—';
    if (have.length >= 2) {
      strong = have.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
      weak = have.entries.reduce((a, b) => a.value <= b.value ? a : b).key;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        DailyCompareCard(userId: widget.userId),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: pop(C.paper, radius: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text('Thời gian học', style: ts(18, w: FontWeight.w800)),
              const Spacer(),
              SizedBox(
                width: 150,
                child: Segmented<String>(
                  value: range,
                  options: const {'week': 'Tuần', 'month': 'Tháng'},
                  onChanged: (v) => setState(() {
                    range = v;
                    sel = null;
                  }),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            SizedBox(
              height: 170,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => sel = i),
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Container(
                          height: max(4.0, 130 * values[i] / mx),
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: pop(
                              sel == i ? C.warning : (i == best ? C.success : C.grape),
                              radius: 7, shadow: 0),
                        ),
                        const SizedBox(height: 4),
                        Text(labels[i], style: ts(11)),
                      ]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            Text(
                total == 0
                    ? 'Chưa có thời gian học. Hoàn thành một bài học để xem biểu đồ tại đây.'
                    : sel == null
                        ? 'Cao nhất: ${labels[best]} · ${values[best]} phút. Nhấn vào cột để xem chi tiết.'
                        : '${labels[sel!]} · đã học ${values[sel!]} phút',
                textAlign: TextAlign.center,
                style: ts(14)),
            const SizedBox(height: 12),
            Row(children: [
              _box('$total', 'tổng số phút', C.sky),
              const SizedBox(width: 12),
              _box('${(total / values.length).round()}',
                  'TB mỗi ${range == 'week' ? 'ngày' : 'tuần'}', C.warning),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: pop(C.paper, radius: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Cân bằng kỹ năng', style: ts(18, w: FontWeight.w800)),
            Text('Tổng hợp từ kết quả bài học và luyện nói của bạn',
                style: ts(12, c: C.soft, w: FontWeight.w500)),
            const SizedBox(height: 12),
            for (final k in _skillNames)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  SizedBox(width: 80, child: Text(_skillVi(k), style: ts(14, w: FontWeight.w800))),
                  Expanded(
                      child: ProgressBar((d.skills[k] ?? 0).toDouble(), color: C.grape)),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 28,
                    child: Text(d.skills.containsKey(k) ? '${d.skills[k]}' : '–',
                        textAlign: TextAlign.right,
                        style: ts(14, w: FontWeight.w800)),
                  ),
                ]),
              ),
            Row(children: [
              _tag('ĐIỂM MẠNH', _skillVi(strong), C.success.withValues(alpha: .3), C.successDark),
              const SizedBox(width: 12),
              _tag('CẦN CẢI THIỆN', _skillVi(weak), C.error.withValues(alpha: .25), C.errorDark),
            ]),
          ]),
        ),
        TestHistoryCard(userId: widget.userId),
      ]),
    );
  }

  Widget _box(String big, String small, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: pop(color, radius: 12, shadow: 2, border: 2),
          child: Column(children: [
            Text(big, style: ts(24, w: FontWeight.w800)),
            Text(small, style: ts(12)),
          ]),
        ),
      );

  Widget _tag(String label, String value, Color bg, Color fg) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: pop(bg, shadow: 2, border: 2),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: ts(12, w: FontWeight.w800, c: fg)),
            Text(value, style: ts(18, w: FontWeight.w800)),
          ]),
        ),
      );
}
