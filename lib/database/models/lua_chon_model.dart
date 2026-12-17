/// Bảng LuaChon: các đáp án của câu trắc nghiệm / điền chỗ trống
class LuaChonModel {
  final int? id;
  final int cauHoiId, thuTu;
  final String noiDung;

  const LuaChonModel({
    this.id,
    required this.cauHoiId,
    required this.thuTu,
    required this.noiDung,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'cauHoiId': cauHoiId,
        'thuTu': thuTu,
        'noiDung': noiDung,
      };

  factory LuaChonModel.fromMap(Map<String, Object?> m) => LuaChonModel(
        id: m['id'] as int?,
        cauHoiId: m['cauHoiId'] as int,
        thuTu: m['thuTu'] as int,
        noiDung: m['noiDung'] as String,
      );
}
