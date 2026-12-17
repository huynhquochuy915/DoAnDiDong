/// Bảng LichSuBaiHoc: mỗi lần hoàn thành một bài học (dùng cho thống kê thời gian học)
class LichSuBaiHocModel {
  final int? id;
  final int nguoiDungId, baiHocId;
  final String ngay; // yyyy-MM-dd
  final int thoiGianGiay, xpNhan, soCauDung, soCauSai;
  final bool hoanHao;

  const LichSuBaiHocModel({
    this.id,
    required this.nguoiDungId,
    required this.baiHocId,
    required this.ngay,
    required this.thoiGianGiay,
    required this.xpNhan,
    required this.soCauDung,
    required this.soCauSai,
    required this.hoanHao,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nguoiDungId': nguoiDungId,
        'baiHocId': baiHocId,
        'ngay': ngay,
        'thoiGianGiay': thoiGianGiay,
        'xpNhan': xpNhan,
        'soCauDung': soCauDung,
        'soCauSai': soCauSai,
        'hoanHao': hoanHao ? 1 : 0,
      };

  factory LichSuBaiHocModel.fromMap(Map<String, Object?> m) => LichSuBaiHocModel(
        id: m['id'] as int?,
        nguoiDungId: m['nguoiDungId'] as int,
        baiHocId: m['baiHocId'] as int,
        ngay: m['ngay'] as String,
        thoiGianGiay: m['thoiGianGiay'] as int,
        xpNhan: m['xpNhan'] as int,
        soCauDung: m['soCauDung'] as int,
        soCauSai: m['soCauSai'] as int,
        hoanHao: ((m['hoanHao'] as int?) ?? 0) == 1,
      );
}
