import 'package:flutter/material.dart';
import 'constants.dart';
import 'grading.dart';
import 'theme.dart';

/// Lớp ánh xạ hiển thị tiếng Việt & quy đổi CEFR cho thang đánh giá
/// (giữ nguyên hoàn toàn `lib/core/grading.dart` để không ảnh hưởng unit test).
class GradeDisplayVi {
  final int minPercent;
  final String rangeLabel;
  final String meaning;
  final String cefr;
  final String messageVi;
  final String nextStepVi;
  final IconData icon;
  final Color color;

  const GradeDisplayVi({
    required this.minPercent,
    required this.rangeLabel,
    required this.meaning,
    required this.cefr,
    required this.messageVi,
    required this.nextStepVi,
    required this.icon,
    required this.color,
  });
}

/// 5 bậc đánh giá khớp 100% ngưỡng trong `lib/core/grading.dart`.
const kGradeDisplaysVi = <GradeDisplayVi>[
  GradeDisplayVi(
    minPercent: 90,
    rangeLabel: '90–100%',
    meaning: 'Xuất sắc',
    cefr: 'B1',
    messageVi: 'Tuyệt vời! Bạn đã nắm vững kiến thức — hãy giữ vững phong độ này nhé.',
    nextStepVi: 'Tiếp tục duy trì đà học và luyện phản xạ thêm với tính năng Hội thoại AI.',
    icon: Icons.emoji_events,
    color: C.success,
  ),
  GradeDisplayVi(
    minPercent: 75,
    rangeLabel: '75–89%',
    meaning: 'Rất tốt',
    cefr: 'A2+',
    messageVi: 'Kết quả rất tốt! Luyện thêm một chút nữa bạn sẽ đạt mức xuất sắc.',
    nextStepVi: 'Xem lại các câu trả lời sai và thử làm lại bài kiểm tra để đạt điểm tuyệt đối.',
    icon: Icons.thumb_up,
    color: C.sky,
  ),
  GradeDisplayVi(
    minPercent: 60,
    rangeLabel: '60–74%',
    meaning: 'Có tiến bộ',
    cefr: 'A2 · Đạt',
    messageVi: 'Bạn đang đi đúng hướng và đã vượt qua ngưỡng đạt của khóa học.',
    nextStepVi: 'Tập trung vào kỹ năng còn yếu và ôn lại các bài học liên quan để nâng điểm.',
    icon: Icons.trending_up,
    color: C.warning,
  ),
  GradeDisplayVi(
    minPercent: 40,
    rangeLabel: '40–59%',
    meaning: 'Cần cố gắng',
    cefr: 'A1',
    messageVi: 'Vẫn còn một số điểm cần cải thiện. Hãy ôn lại bài học rồi thử lại nhé.',
    nextStepVi: 'Quay lại ôn các bài học cốt lõi và sổ từ vựng trước khi thi lại.',
    icon: Icons.fitness_center,
    color: C.bubble,
  ),
  GradeDisplayVi(
    minPercent: 0,
    rangeLabel: '0–39%',
    meaning: 'Cần ôn tập',
    cefr: 'Cần ôn tập',
    messageVi: 'Bạn nên ôn kỹ lại toàn bộ bài học và từ vựng trước khi làm bài kiểm tra lại.',
    nextStepVi: 'Bắt đầu ôn từ Bài 1 và học đều đặn các thẻ Flashcard trong Sổ từ vựng.',
    icon: Icons.menu_book,
    color: C.error,
  ),
];

/// Ánh xạ điểm phần trăm (0..100) sang thông tin hiển thị tiếng Việt,
/// luôn đồng bộ ngưỡng với `gradeOf(percent)` trong `grading.dart`.
GradeDisplayVi gradeDisplayOf(int percent) {
  final g = gradeOf(percent);
  return kGradeDisplaysVi.firstWhere(
    (d) => d.minPercent == g.minPercent,
    orElse: () => kGradeDisplaysVi.last,
  );
}

/// Hộp thoại giải thích Thang đánh giá 5 bậc, quy đổi CEFR và công thức Tiến bộ hằng ngày.
Future<void> showGradingScaleDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: C.ink, width: 2.5),
      ),
      title: Row(
        children: [
          const Icon(Icons.grading_rounded, color: C.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Thang đánh giá & Quy đổi', style: ts(18, w: FontWeight.w900)),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ngưỡng đạt Bài kiểm tra cuối khóa: ≥ $kTestPassPercent%',
              style: ts(12.5, w: FontWeight.w800, c: C.primary),
            ),
            const SizedBox(height: 10),
            for (final item in kGradeDisplaysVi)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.ink, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(item.icon, size: 18, color: C.ink),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.rangeLabel} · ${item.meaning}',
                            style: ts(13, w: FontWeight.w800),
                          ),
                          Text(
                            item.messageVi,
                            style: ts(11.5, w: FontWeight.w500, c: C.soft, h: 1.25),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: C.paper,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: C.ink, width: 1.4),
                      ),
                      child: Text(
                        item.cefr,
                        style: ts(11, w: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: C.cream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.ink, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Công thức "Tiến bộ hằng ngày"',
                    style: ts(13, w: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• Điểm chất lượng trong ngày là trung bình các chỉ số bạn có hoạt động: Độ chính xác bài học, Điểm luyện nói (không tính chế độ minh họa) và Điểm kiểm tra cuối khóa.\n'
                    '• Khi so sánh Hôm nay với Hôm qua, hệ thống chỉ dùng các chỉ số cùng có ở cả hai ngày để đảm bảo công bằng.\n'
                    '• Ngưỡng dung sai ±$kTrendTolerance điểm: chênh lệch từ +$kTrendTolerance điểm trở lên là Tiến bộ, từ -$kTrendTolerance điểm trở xuống là Giảm điểm, trong khoảng ±${kTrendTolerance - 1} điểm là Giữ vững phong độ.',
                    style: ts(11.5, w: FontWeight.w500, c: C.soft, h: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text('Đóng', style: ts(14, w: FontWeight.w800, c: C.primary)),
        ),
      ],
    ),
  );
}
