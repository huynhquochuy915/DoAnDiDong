/// Bảng TuSapXep: các từ (đúng thứ tự) của câu sắp xếp câu
class TuSapXepModel {
  final int? id;
  final int cauHoiId, thuTu;
  final String tu;

  const TuSapXepModel({
    this.id,
    required this.cauHoiId,
    required this.thuTu,
    required this.tu,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'cauHoiId': cauHoiId,
        'thuTu': thuTu,
        'tu': tu,
      };

  factory TuSapXepModel.fromMap(Map<String, Object?> m) => TuSapXepModel(
        id: m['id'] as int?,
        cauHoiId: m['cauHoiId'] as int,
        thuTu: m['thuTu'] as int,
        tu: m['tu'] as String,
      );
}
