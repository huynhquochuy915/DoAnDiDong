/// Bảng BaiHoc: 8 bài trên lộ trình
class BaiHocModel {
  final int id;
  final String tieuDe;
  final int thuTu;
  final int phienBan; // phiên bản nội dung (tăng khi cập nhật bài trên Firestore)

  const BaiHocModel(
      {required this.id,
      required this.tieuDe,
      required this.thuTu,
      this.phienBan = 1});

  Map<String, Object?> toMap() =>
      {'id': id, 'tieuDe': tieuDe, 'thuTu': thuTu, 'phienBan': phienBan};

  factory BaiHocModel.fromMap(Map<String, Object?> m) => BaiHocModel(
        id: m['id'] as int,
        tieuDe: m['tieuDe'] as String,
        thuTu: m['thuTu'] as int,
        phienBan: (m['phienBan'] as int?) ?? 1,
      );
}
