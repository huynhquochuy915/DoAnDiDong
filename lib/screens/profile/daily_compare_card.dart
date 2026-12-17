import 'package:flutter/material.dart';
import '../../core/daily_review.dart';
import '../../core/grading.dart';
import '../../core/grading_display.dart';
import '../../core/theme.dart';
import '../../database/database_helper.dart';
import '../../models/app_state.dart';

/// Thẻ "Today vs Yesterday" trong tab Stats: kết luận tiến bộ / giữ phong độ /
/// kém hơn, kèm thang đánh giá của hôm nay và bảng số liệu từng chỉ số.
/// Số liệu đọc từ SQLite (LichSuBaiHoc, LichSuLuyenNoi và KetQuaKiemTra), mỗi lần mở tab là tính lại.
class DailyCompareCard extends StatefulWidget {
  final int userId;
  const DailyCompareCard({super.key, required this.userId});

  @override
  State<DailyCompareCard> createState() => _DailyCompareCardState();
}

class _DailyCompareCardState extends State<DailyCompareCard> {
  late final Future<DailyReview> _future = _load();

  Future<DailyReview> _load() async {
    try {
      final db = DatabaseHelper.instance;
      final now = DateTime.now();
      final today = AppState.dayOf(now);
      final yesterday = AppState.dayOf(now.subtract(const Duration(days: 1)));
      return DailyReview.compare(
        await db.dayStats(widget.userId, today),
        await db.dayStats(widget.userId, yesterday),
      );
    } catch (_) {
      // Phân biệt lỗi đọc dữ liệu với trường hợp người học chưa có hoạt động.
      return DailyReview.unavailable();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<DailyReview>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _content(snap.data!);
        },
      );

  Color _tone(Trend t) {
    switch (t) {
      case Trend.up:
        return C.success;
      case Trend.same:
        return C.warning;
      case Trend.down:
        return C.error;
      case Trend.noToday:
      case Trend.noYesterday:
      case Trend.notComparable:
      case Trend.unavailable:
        return C.locked;
    }
  }

  IconData _icon(Trend t) {
    switch (t) {
      case Trend.up:
        return Icons.trending_up;
      case Trend.same:
        return Icons.trending_flat;
      case Trend.down:
        return Icons.trending_down;
      case Trend.noToday:
        return Icons.hourglass_empty;
      case Trend.noYesterday:
        return Icons.flag_outlined;
      case Trend.notComparable:
        return Icons.compare_arrows;
      case Trend.unavailable:
        return Icons.error_outline;
    }
  }

  String _pct(int? v) => v == null ? '–' : '$v%';
  String _num(int? v) => v == null ? '–' : '$v';
  int? _diff(int? today, int? yesterday) =>
      (today == null || yesterday == null) ? null : today - yesterday;

  Widget _arrow(int? d) {
    if (d == null || d == 0) {
      return const Icon(Icons.remove, size: 18, color: C.soft);
    }
    return d > 0
        ? const Icon(Icons.arrow_upward, size: 18, color: C.successDark)
        : const Icon(Icons.arrow_downward, size: 18, color: C.errorDark);
  }

  Widget _row(String label, String yesterday, String today, int? delta,
          {bool head = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: ts(13, w: head ? FontWeight.w800 : FontWeight.w500,
                      c: head ? C.soft : C.ink))),
          SizedBox(
              width: 64,
              child: Text(yesterday,
                  textAlign: TextAlign.center,
                  style: ts(13,
                      w: head ? FontWeight.w800 : FontWeight.w500, c: C.soft))),
          SizedBox(
              width: 64,
              child: Text(today,
                  textAlign: TextAlign.center,
                  style: ts(14, w: FontWeight.w800, c: head ? C.soft : C.ink))),
          SizedBox(width: 28, child: head ? null : _arrow(delta)),
        ]),
      );

  String _headlineVi(DailyReview r) {
    switch (r.trend) {
      case Trend.up:
        return 'Hôm nay bạn đã tiến bộ (+${r.delta ?? 0} điểm)!';
      case Trend.same:
        return 'Giữ vững phong độ so với hôm qua!';
      case Trend.down:
        return 'Giảm ${-(r.delta ?? 0)} điểm so với hôm qua';
      case Trend.noToday:
        return 'Hôm nay bạn chưa học bài nào';
      case Trend.noYesterday:
        return 'Ngày đầu có dữ liệu học tập!';
      case Trend.notComparable:
        return 'Chưa đủ chỉ số chung để so sánh';
      case Trend.unavailable:
        return 'Không thể tải dữ liệu so sánh hôm nay';
    }
  }

  String _adviceVi(DailyReview r) {
    switch (r.trend) {
      case Trend.up:
        return 'Tiếp tục duy trì đà học tập tuyệt vời này nhé!';
      case Trend.same:
        return 'Kết quả ổn định — hãy thử thêm một bài luyện nói hoặc từ vựng mới.';
      case Trend.down:
        return 'Đừng lo! Hãy ôn lại các từ trong Sổ từ vựng để tăng độ chính xác.';
      case Trend.noToday:
        return 'Hoàn thành 1 bài học hoặc luyện nói để ghi nhận tiến độ hôm nay.';
      case Trend.noYesterday:
        return 'Tiếp tục học vào ngày mai để xem mức độ tiến bộ hằng ngày nhé.';
      case Trend.notComparable:
        return 'Hoàn thành cùng dạng hoạt động giữa hai ngày để so sánh chính xác hơn.';
      case Trend.unavailable:
        return 'Vui lòng thử mở lại mục Thống kê sau giây lát.';
    }
  }

  Widget _content(DailyReview r) {
    final t = r.today, y = r.yesterday;
    final score = t.score;
    final grade = score == null ? null : gradeOf(score);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: pop(C.paper, radius: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(
          children: [
            Expanded(
              child: Text('Hôm nay so với Hôm qua', style: ts(18, w: FontWeight.w800)),
            ),
            GestureDetector(
              onTap: () => showGradingScaleDialog(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: pop(C.cream, radius: 99, shadow: 1, border: 1.6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.grading_rounded, size: 14, color: C.primary),
                    const SizedBox(width: 4),
                    Text('Xem thang đánh giá',
                        style: ts(11, w: FontWeight.w800, c: C.primary)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: pop(_tone(r.trend), radius: 14, shadow: 2, border: 2),
          child: Row(children: [
            Icon(_icon(r.trend), size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_headlineVi(r), style: ts(16, w: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(_adviceVi(r), style: ts(13, w: FontWeight.w500, h: 1.3)),
              ]),
            ),
          ]),
        ),
        if (grade != null) ...[
          const SizedBox(height: 12),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: pop(grade.color, radius: 99, shadow: 0, border: 2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(grade.icon, size: 16),
                const SizedBox(width: 6),
                Text(grade.meaning, style: ts(13, w: FontWeight.w800)),
              ]),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Text('Điểm hôm nay: $score/100',
                    style: ts(13, w: FontWeight.w600))),
          ]),
        ],
        const SizedBox(height: 12),
        _row('Chỉ số', 'Hôm qua', 'Hôm nay', null, head: true),
        const Divider(height: 1, color: C.ink),
        _row('Độ chính xác', _pct(y.accuracy), _pct(t.accuracy),
            _diff(t.accuracy, y.accuracy)),
        _row('Điểm luyện nói', _pct(y.speaking), _pct(t.speaking),
            _diff(t.speaking, y.speaking)),
        _row('Kiểm tra cuối khóa', _pct(y.finalTest), _pct(t.finalTest),
            _diff(t.finalTest, y.finalTest)),
        _row('Phút đã học', _num(y.minutes), _num(t.minutes), t.minutes - y.minutes),
        _row('XP kiếm được', _num(y.xp), _num(t.xp), t.xp - y.xp),
        _row('Số bài đã học', _num(y.lessons), _num(t.lessons), t.lessons - y.lessons),
        const SizedBox(height: 6),
        Text(
            'Đánh giá hằng ngày dựa trên các chỉ số chất lượng (độ chính xác, luyện nói và kiểm tra cuối khóa). '
            'So sánh giữa hai ngày chỉ dùng các chỉ số cùng có ở cả hai ngày. '
            'Số phút học và XP được hiển thị để tham khảo.',
            style: ts(11, c: C.soft, w: FontWeight.w500)),
      ]),
    );
  }
}
