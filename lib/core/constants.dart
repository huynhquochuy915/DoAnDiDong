/// UC03 – Luyện phát âm / hội thoại: đạt khi nói đúng từ 80% số từ trở lên.
/// Đổi một chỗ này là cả app (phát âm + hội thoại) đổi theo.
const int kPassPercent = 80;

/// So sánh bằng số nguyên để tránh sai số số thực (vd. 4/5 so với 0.8).
bool isPassing(int correct, int total) =>
    total > 0 && correct * 100 >= kPassPercent * total;

/// Bài kiểm tra cuối khoá: đạt khi đúng từ 60% số câu trở lên.
const int kTestPassPercent = 60;

/// So sánh hôm nay với hôm qua: điểm chất lượng lệch dưới ngần này thì coi là
/// "giữ phong độ" (không tính là tiến bộ hay kém đi).
const int kTrendTolerance = 3;
