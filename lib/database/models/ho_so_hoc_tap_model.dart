import 'dart:convert';

import '../../models/app_state.dart';

/// Bảng HoSoHocTap: tiến độ học của mỗi người dùng (1 dòng / người)
class HoSoHocTapModel {
  final int nguoiDungId;
  final String capDo, mucTieu;
  final int phutMoiNgay, xp, tim;
  final int thoiGianHoiTim; // mốc (ms) bắt đầu đếm 4 giờ hồi 1 tim; 0 = tim đầy
  final int chuoi, baiDaXong;
  final String ngayHocCuoi, ngayDem; // yyyy-MM-dd
  final int baiHomNay, xpHomNay, onHomNay, tongSoBai, baiHoanHao;
  final String tienDoMucTieu; // JSON {mucTieu: số bài đã xong} của các mục tiêu khác

  const HoSoHocTapModel({
    required this.nguoiDungId,
    required this.capDo,
    required this.mucTieu,
    required this.phutMoiNgay,
    required this.xp,
    required this.tim,
    required this.thoiGianHoiTim,
    required this.chuoi,
    required this.baiDaXong,
    required this.ngayHocCuoi,
    required this.ngayDem,
    required this.baiHomNay,
    required this.xpHomNay,
    required this.onHomNay,
    required this.tongSoBai,
    required this.baiHoanHao,
    this.tienDoMucTieu = '{}',
  });

  factory HoSoHocTapModel.fromState(AppState s) => HoSoHocTapModel(
        nguoiDungId: s.userId,
        capDo: s.prefs.level,
        mucTieu: s.prefs.goal,
        phutMoiNgay: s.prefs.minutes,
        xp: s.xp,
        tim: s.hearts,
        thoiGianHoiTim: s.thoiGianHoiTim,
        chuoi: s.streak,
        baiDaXong: s.done,
        ngayHocCuoi: s.lastStudy,
        ngayDem: s.dayKey,
        baiHomNay: s.dLessons,
        xpHomNay: s.dXp,
        onHomNay: s.dReviews,
        tongSoBai: s.lessonsDone,
        baiHoanHao: s.perfectLessons,
        tienDoMucTieu: jsonEncode(s.doneByGoal),
      );

  Map<String, Object?> toMap() => {
        'nguoiDungId': nguoiDungId,
        'capDo': capDo,
        'mucTieu': mucTieu,
        'phutMoiNgay': phutMoiNgay,
        'xp': xp,
        'tim': tim,
        'thoiGianHoiTim': thoiGianHoiTim,
        'chuoi': chuoi,
        'baiDaXong': baiDaXong,
        'ngayHocCuoi': ngayHocCuoi,
        'ngayDem': ngayDem,
        'baiHomNay': baiHomNay,
        'xpHomNay': xpHomNay,
        'onHomNay': onHomNay,
        'tongSoBai': tongSoBai,
        'baiHoanHao': baiHoanHao,
        'tienDoMucTieu': tienDoMucTieu,
      };

  factory HoSoHocTapModel.fromMap(Map<String, Object?> m) => HoSoHocTapModel(
        nguoiDungId: m['nguoiDungId'] as int,
        capDo: m['capDo'] as String,
        mucTieu: m['mucTieu'] as String,
        phutMoiNgay: m['phutMoiNgay'] as int,
        xp: m['xp'] as int,
        tim: m['tim'] as int,
        thoiGianHoiTim: (m['thoiGianHoiTim'] as int?) ?? 0,
        chuoi: m['chuoi'] as int,
        baiDaXong: m['baiDaXong'] as int,
        ngayHocCuoi: m['ngayHocCuoi'] as String,
        ngayDem: (m['ngayDem'] as String?) ?? '',
        baiHomNay: (m['baiHomNay'] as int?) ?? 0,
        xpHomNay: (m['xpHomNay'] as int?) ?? 0,
        onHomNay: (m['onHomNay'] as int?) ?? 0,
        tongSoBai: (m['tongSoBai'] as int?) ?? 0,
        baiHoanHao: (m['baiHoanHao'] as int?) ?? 0,
        tienDoMucTieu: (m['tienDoMucTieu'] as String?) ?? '{}',
      );
}
