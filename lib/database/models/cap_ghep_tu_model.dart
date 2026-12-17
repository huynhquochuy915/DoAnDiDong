/// Bảng CapGhepTu: các cặp tiếng Anh - tiếng Việt của câu ghép từ
class CapGhepTuModel {
  final int? id;
  final int cauHoiId, thuTu;
  final String en, vi;

  const CapGhepTuModel({
    this.id,
    required this.cauHoiId,
    required this.thuTu,
    required this.en,
    required this.vi,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'cauHoiId': cauHoiId,
        'thuTu': thuTu,
        'en': en,
        'vi': vi,
      };

  factory CapGhepTuModel.fromMap(Map<String, Object?> m) => CapGhepTuModel(
        id: m['id'] as int?,
        cauHoiId: m['cauHoiId'] as int,
        thuTu: m['thuTu'] as int,
        en: m['en'] as String,
        vi: m['vi'] as String,
      );
}
