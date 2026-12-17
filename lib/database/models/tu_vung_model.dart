/// Bảng TuVung: từ điển từ vựng dùng chung (seed từ các bài học)
class TuVungModel {
  final int? id;
  final String en, vi, ipa, viDu;

  const TuVungModel({
    this.id,
    required this.en,
    required this.vi,
    this.ipa = '',
    this.viDu = '',
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'en': en,
        'vi': vi,
        'ipa': ipa,
        'viDu': viDu,
      };

  factory TuVungModel.fromMap(Map<String, Object?> m) => TuVungModel(
        id: m['id'] as int?,
        en: m['en'] as String,
        vi: m['vi'] as String,
        ipa: (m['ipa'] as String?) ?? '',
        viDu: (m['viDu'] as String?) ?? '',
      );
}
