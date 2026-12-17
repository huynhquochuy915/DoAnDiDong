import '../../models/vocab_card.dart';

/// Bảng SoTuVung: sổ từ vựng (flashcard) của từng người dùng
class SoTuVungModel {
  final int nguoiDungId, id, thuTu;
  final int? tuVungId; // liên kết tới TuVung nếu từ có trong từ điển
  final String en, vi, ipa, viDu;
  final bool daLuu;
  final int hop; // 0..3
  final int hanOnMs; // thời điểm cần ôn lại (ms từ 1970)
  final int capNhatMs; // lần sửa cuối của chính thẻ này (dùng khi đồng bộ nhiều thiết bị)

  const SoTuVungModel({
    required this.nguoiDungId,
    required this.id,
    required this.thuTu,
    this.tuVungId,
    required this.en,
    required this.vi,
    required this.ipa,
    required this.viDu,
    required this.daLuu,
    required this.hop,
    required this.hanOnMs,
    this.capNhatMs = 0,
  });

  factory SoTuVungModel.fromCard(int nguoiDungId, int thuTu, VocabCard c) =>
      SoTuVungModel(
        nguoiDungId: nguoiDungId,
        id: c.id,
        thuTu: thuTu,
        en: c.en,
        vi: c.vi,
        ipa: c.ipa,
        viDu: c.example,
        daLuu: c.saved,
        hop: c.box,
        hanOnMs: c.dueAtMs,
        capNhatMs: c.updatedAtMs,
      );

  VocabCard toCard() => VocabCard(id, en, vi, ipa, viDu,
      saved: daLuu, box: hop, dueAtMs: hanOnMs, updatedAtMs: capNhatMs);

  Map<String, Object?> toMap() => {
        'nguoiDungId': nguoiDungId,
        'id': id,
        'thuTu': thuTu,
        'tuVungId': tuVungId,
        'en': en,
        'vi': vi,
        'ipa': ipa,
        'viDu': viDu,
        'daLuu': daLuu ? 1 : 0,
        'hop': hop,
        'hanOnMs': hanOnMs,
        'capNhatMs': capNhatMs,
      };

  factory SoTuVungModel.fromMap(Map<String, Object?> m) => SoTuVungModel(
        nguoiDungId: m['nguoiDungId'] as int,
        id: m['id'] as int,
        thuTu: (m['thuTu'] as int?) ?? 0,
        tuVungId: m['tuVungId'] as int?,
        en: m['en'] as String,
        vi: m['vi'] as String,
        ipa: (m['ipa'] as String?) ?? '',
        viDu: (m['viDu'] as String?) ?? '',
        daLuu: ((m['daLuu'] as int?) ?? 0) == 1,
        hop: (m['hop'] as int?) ?? 0,
        hanOnMs: m['hanOnMs'] as int,
        capNhatMs: (m['capNhatMs'] as int?) ?? 0,
      );
}
