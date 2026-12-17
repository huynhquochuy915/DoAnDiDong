/// Bảng NhacHoc: cài đặt nhắc học hằng ngày (1 dòng / người)
class NhacHocModel {
  final int nguoiDungId;
  final bool bat;
  final int gio, phut;

  const NhacHocModel({
    required this.nguoiDungId,
    required this.bat,
    required this.gio,
    required this.phut,
  });

  Map<String, Object?> toMap() => {
        'nguoiDungId': nguoiDungId,
        'bat': bat ? 1 : 0,
        'gio': gio,
        'phut': phut,
      };

  factory NhacHocModel.fromMap(Map<String, Object?> m) => NhacHocModel(
        nguoiDungId: m['nguoiDungId'] as int,
        bat: ((m['bat'] as int?) ?? 0) == 1,
        gio: (m['gio'] as int?) ?? 19,
        phut: (m['phut'] as int?) ?? 0,
      );
}
