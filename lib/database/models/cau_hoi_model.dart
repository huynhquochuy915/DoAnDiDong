/// Bảng CauHoi: câu hỏi của từng bài học
class CauHoiModel {
  final int id, baiHocId, thuTu;
  final String loai; // choice | match | listenType | order | fill
  final String noiDung, dapAn;
  final String? cauPhatAm; // câu đọc lên (nếu có)
  final String cauViet; // nghĩa tiếng Việt / câu có ___
  final String tuLuuJson; // JSON [[en, vi, ipa, ví dụ], ...]: từ đưa vào sổ khi làm sai

  const CauHoiModel({
    required this.id,
    required this.baiHocId,
    required this.thuTu,
    required this.loai,
    required this.noiDung,
    required this.dapAn,
    this.cauPhatAm,
    this.cauViet = '',
    this.tuLuuJson = '[]',
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'baiHocId': baiHocId,
        'thuTu': thuTu,
        'loai': loai,
        'noiDung': noiDung,
        'dapAn': dapAn,
        'cauPhatAm': cauPhatAm,
        'cauViet': cauViet,
        'tuLuuJson': tuLuuJson,
      };

  factory CauHoiModel.fromMap(Map<String, Object?> m) => CauHoiModel(
        id: m['id'] as int,
        baiHocId: m['baiHocId'] as int,
        thuTu: m['thuTu'] as int,
        loai: m['loai'] as String,
        noiDung: m['noiDung'] as String,
        dapAn: (m['dapAn'] as String?) ?? '',
        cauPhatAm: m['cauPhatAm'] as String?,
        cauViet: (m['cauViet'] as String?) ?? '',
        tuLuuJson: (m['tuLuuJson'] as String?) ?? '[]',
      );
}
