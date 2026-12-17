/// Bảng LichSuTraLoi: từng câu trả lời đúng/sai (dùng cho biểu đồ kỹ năng)
class LichSuTraLoiModel {
  final int? id;
  final int nguoiDungId, cauHoiId;
  final String kyNang; // Reading | Listening | Writing
  final bool dung;
  final int thoiDiem; // ms từ 1970

  const LichSuTraLoiModel({
    this.id,
    required this.nguoiDungId,
    required this.cauHoiId,
    required this.kyNang,
    required this.dung,
    required this.thoiDiem,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nguoiDungId': nguoiDungId,
        'cauHoiId': cauHoiId,
        'kyNang': kyNang,
        'dung': dung ? 1 : 0,
        'thoiDiem': thoiDiem,
      };

  factory LichSuTraLoiModel.fromMap(Map<String, Object?> m) => LichSuTraLoiModel(
        id: m['id'] as int?,
        nguoiDungId: m['nguoiDungId'] as int,
        cauHoiId: m['cauHoiId'] as int,
        kyNang: m['kyNang'] as String,
        dung: ((m['dung'] as int?) ?? 0) == 1,
        thoiDiem: m['thoiDiem'] as int,
      );
}
