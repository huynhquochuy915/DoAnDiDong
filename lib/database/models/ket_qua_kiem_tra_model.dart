import 'dart:convert';

/// Bảng KetQuaKiemTra: mỗi lần làm xong một bài kiểm tra (hiện tại: loai = 'final',
/// bài kiểm tra cuối khoá). Chỉ lưu phần trăm; bậc đánh giá (Tốt, Khá...) được tính
/// lại bằng gradeOf() khi hiển thị nên đổi thang đánh giá không làm lệch dữ liệu cũ.
class KetQuaKiemTraModel {
  final int? id;
  final int nguoiDungId;
  final String loai; // 'final'
  final String ngay; // yyyy-MM-dd
  final int thoiDiem; // mili giây từ 1970
  final int soCauDung, tongSoCau, phanTram, thoiGianGiay;
  final String chiTiet; // JSON điểm từng kỹ năng, vd {"Reading":80,"Listening":50}

  const KetQuaKiemTraModel({
    this.id,
    required this.nguoiDungId,
    required this.loai,
    required this.ngay,
    required this.thoiDiem,
    required this.soCauDung,
    required this.tongSoCau,
    required this.phanTram,
    required this.thoiGianGiay,
    this.chiTiet = '{}',
  });

  /// Điểm từng kỹ năng (0..100), đọc từ [chiTiet]. Lỗi định dạng thì trả về map rỗng.
  Map<String, int> get skills {
    try {
      final m = jsonDecode(chiTiet) as Map<String, dynamic>;
      return {for (final e in m.entries) e.key: (e.value as num).toInt()};
    } catch (_) {
      return const {};
    }
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nguoiDungId': nguoiDungId,
        'loai': loai,
        'ngay': ngay,
        'thoiDiem': thoiDiem,
        'soCauDung': soCauDung,
        'tongSoCau': tongSoCau,
        'phanTram': phanTram,
        'thoiGianGiay': thoiGianGiay,
        'chiTiet': chiTiet,
      };

  factory KetQuaKiemTraModel.fromMap(Map<String, Object?> m) =>
      KetQuaKiemTraModel(
        id: m['id'] as int?,
        nguoiDungId: m['nguoiDungId'] as int,
        loai: m['loai'] as String,
        ngay: m['ngay'] as String,
        thoiDiem: m['thoiDiem'] as int,
        soCauDung: m['soCauDung'] as int,
        tongSoCau: m['tongSoCau'] as int,
        phanTram: m['phanTram'] as int,
        thoiGianGiay: m['thoiGianGiay'] as int,
        chiTiet: (m['chiTiet'] as String?) ?? '{}',
      );
}
