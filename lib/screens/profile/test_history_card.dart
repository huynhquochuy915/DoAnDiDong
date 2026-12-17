import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/theme.dart';
import '../../database/database_helper.dart';
import '../../database/models/ket_qua_kiem_tra_model.dart';

/// Thẻ "Final Test History" trong tab Stats: kết quả mới nhất, mức tăng/giảm
/// so với lần LIỀN TRƯỚC và danh sách 5 lần làm gần đây.
class TestHistoryCard extends StatefulWidget {
  final int userId;
  const TestHistoryCard({super.key, required this.userId});

  @override
  State<TestHistoryCard> createState() => _TestHistoryCardState();
}

class _TestHistoryCardState extends State<TestHistoryCard> {
  late final Future<List<KetQuaKiemTraModel>> _future = _load();

  Future<List<KetQuaKiemTraModel>> _load() async {
    try {
      return await DatabaseHelper.instance.testHistory(widget.userId, limit: 5);
    } catch (_) {
      return const [];
    }
  }

  String _mmss(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => FutureBuilder<List<KetQuaKiemTraModel>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const SizedBox.shrink();
          return _content(snap.data!);
        },
      );

  Widget _attempt(KetQuaKiemTraModel r, {int? delta}) {
    final g = gradeOf(r.phanTram);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.ngay, style: ts(13, w: FontWeight.w500)),
              Text('${r.soCauDung}/${r.tongSoCau} câu đúng · ${_mmss(r.thoiGianGiay)}',
                  style: ts(11, c: C.soft, w: FontWeight.w500)),
            ]),
          ),
          Text('${r.phanTram}%', style: ts(14, w: FontWeight.w800)),
          const SizedBox(width: 10),
          Container(
            width: 110,
            padding: const EdgeInsets.symmetric(vertical: 3),
            decoration: pop(g.color, radius: 99, shadow: 0, border: 2),
            child: Text(g.meaning,
                textAlign: TextAlign.center, style: ts(12, w: FontWeight.w800)),
          ),
        ]),
        // so sánh mỗi lượt với lần liền trước của lượt đó (nếu có)
        if (delta != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(children: [
              Icon(
                delta > 0
                    ? Icons.trending_up
                    : delta < 0
                        ? Icons.trending_down
                        : Icons.trending_flat,
                size: 16,
                color: delta > 0
                    ? C.successDark
                    : delta < 0
                        ? C.errorDark
                        : C.soft,
              ),
              const SizedBox(width: 4),
              Text(
                delta > 0
                    ? '+$delta điểm so với lần trước'
                    : delta < 0
                        ? '$delta điểm so với lần trước'
                        : 'Bằng điểm lần trước',
                style: ts(12,
                    c: delta > 0
                        ? C.successDark
                        : delta < 0
                            ? C.errorDark
                            : C.soft,
                    w: FontWeight.w500),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _content(List<KetQuaKiemTraModel> list) {
    // list: mới nhất trước (tối đa 5 lần gần đây)
    String summary;
    String? nextStep;
    if (list.isEmpty) {
      summary = 'Hoàn thành tất cả các bài học để mở khóa bài kiểm tra cuối khóa (đạt ≥ $kTestPassPercent%).';
    } else if (list.length == 1) {
      summary = 'Đã hoàn thành lần đầu! Làm lại sau khi ôn tập để xem sự tiến bộ của bạn.';
      nextStep = gradeOf(list.first.phanTram).nextStep;
    } else {
      // so sánh lần mới nhất (index 0) với lần liền trước (index 1)
      final d = list[0].phanTram - list[1].phanTram;
      summary = d > 0
          ? 'Tăng $d điểm so với lần trước. Bạn đang tiến bộ rõ rệt!'
          : d < 0
              ? 'Thấp hơn ${-d} điểm so với lần trước. Hãy ôn tập thêm nhé!'
              : 'Giữ nguyên điểm số so với lần trước.';
      nextStep = gradeOf(list.first.phanTram).nextStep;
    }

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: pop(C.paper, radius: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Lịch sử kiểm tra cuối khóa', style: ts(18, w: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(summary, style: ts(12, c: C.soft, w: FontWeight.w500, h: 1.3)),
        if (nextStep != null && nextStep.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('💡 $nextStep', style: ts(12, c: C.grape, w: FontWeight.w500, h: 1.3)),
        ],
        for (var idx = 0; idx < list.length; idx++)
          _attempt(
            list[idx],
            // delta = điểm lần idx so với lần idx+1 (lần liền trước nó trong list)
            delta: idx + 1 < list.length
                ? list[idx].phanTram - list[idx + 1].phanTram
                : null,
          ),
      ]),
    );
  }
}
