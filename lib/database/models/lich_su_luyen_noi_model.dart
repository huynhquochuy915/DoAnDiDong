/// Bảng LichSuLuyenNoi: kết quả mỗi lượt luyện phát âm / hội thoại (UC03)
class LichSuLuyenNoiModel {
  final int? id;
  final int nguoiDungId;
  final String loai; // pronounce | conversation
  final String cauMau, cauNhanDien;
  final int diem; // 0..100
  final bool dat; // diem >= kPassPercent
  final bool cheDoDemo; // true: máy không có nhận diện giọng nói, kết quả mô phỏng
  final int thoiDiem; // ms từ 1970
  final String ngay; // yyyy-MM-dd

  const LichSuLuyenNoiModel({
    this.id,
    required this.nguoiDungId,
    required this.loai,
    required this.cauMau,
    required this.cauNhanDien,
    required this.diem,
    required this.dat,
    required this.cheDoDemo,
    required this.thoiDiem,
    required this.ngay,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nguoiDungId': nguoiDungId,
        'loai': loai,
        'cauMau': cauMau,
        'cauNhanDien': cauNhanDien,
        'diem': diem,
        'dat': dat ? 1 : 0,
        'cheDoDemo': cheDoDemo ? 1 : 0,
        'thoiDiem': thoiDiem,
        'ngay': ngay,
      };

  factory LichSuLuyenNoiModel.fromMap(Map<String, Object?> m) =>
      LichSuLuyenNoiModel(
        id: m['id'] as int?,
        nguoiDungId: m['nguoiDungId'] as int,
        loai: m['loai'] as String,
        cauMau: m['cauMau'] as String,
        cauNhanDien: (m['cauNhanDien'] as String?) ?? '',
        diem: m['diem'] as int,
        dat: ((m['dat'] as int?) ?? 0) == 1,
        cheDoDemo: ((m['cheDoDemo'] as int?) ?? 0) == 1,
        thoiDiem: m['thoiDiem'] as int,
        ngay: m['ngay'] as String,
      );
}
