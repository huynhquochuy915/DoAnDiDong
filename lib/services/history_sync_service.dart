import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/logger.dart';
import '../firebase/firebase_service.dart';
import '../models/app_state.dart';

/// Đẩy lịch sử học (bài học, bài kiểm tra, luyện nói, hội thoại AI) lên Firestore.
///
/// - Document có id cố định theo thời điểm nên ghi lại nhiều lần vẫn không bị trùng.
/// - Ghi thất bại (mất mạng, chưa đăng nhập cloud) thì bản ghi được xếp vào hàng đợi
///   (SharedPreferences) và gửi lại ở lần đồng bộ thành công kế tiếp ([flushOutbox]).
class HistorySyncService {
  HistorySyncService._();
  static final HistorySyncService instance = HistorySyncService._();

  static const _kOutboxKey = 'history_outbox_v1';
  static const _kAiLogKey = 'cloud_ai_log_enabled_v1';
  static const _maxOutbox = 200;
  bool _flushing = false;

  /// Người dùng có cho phép lưu hội thoại AI lên đám mây không (mặc định: có).
  Future<bool> aiLogEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_kAiLogKey) ?? true;

  Future<void> setAiLogEnabled(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(_kAiLogKey, v);

  Future<void> lessonHistory({
    required int userId,
    required int baiHocId,
    required int seconds,
    required int xp,
    required int right,
    required int wrong,
    required bool perfect,
  }) {
    final now = DateTime.now();
    final at = now.millisecondsSinceEpoch;
    return _write(userId, 'lesson_history', '${at}_$baiHocId', {
      'baiHocId': baiHocId,
      'ngay': AppState.dayOf(now),
      'thoiDiem': at,
      'thoiGianGiay': seconds,
      'xpNhan': xp,
      'soCauDung': right,
      'soCauSai': wrong,
      'hoanHao': perfect,
    });
  }

  Future<void> testResult({
    required int userId,
    required String kind,
    required int right,
    required int total,
    required int seconds,
    required Map<String, int> skills,
  }) {
    final now = DateTime.now();
    final at = now.millisecondsSinceEpoch;
    return _write(userId, 'test_results', '${at}_$kind', {
      'loai': kind,
      'ngay': AppState.dayOf(now),
      'thoiDiem': at,
      'soCauDung': right,
      'tongSoCau': total,
      'phanTram': total == 0 ? 0 : (right * 100 / total).round(),
      'thoiGianGiay': seconds,
      'kyNang': skills,
    });
  }

  Future<void> speakingHistory({
    required int userId,
    required String kind,
    required String target,
    required String heard,
    required int score,
    required bool passed,
    required bool demo,
  }) {
    final now = DateTime.now();
    final at = now.millisecondsSinceEpoch;
    return _write(userId, 'speaking_history', '$at', {
      'loai': kind,
      'cauMau': target,
      'cauNhanDien': heard,
      'diem': score,
      'dat': passed,
      'cheDoDemo': demo,
      'thoiDiem': at,
      'ngay': AppState.dayOf(now),
    });
  }

  Future<void> aiConversationTurn({
    required int userId,
    required String scenarioId,
    required String userText,
    required String aiReply,
    required String correction,
    required int score,
    required String provider,
  }) async {
    if (!await aiLogEnabled()) return; // người dùng đã tắt lưu hội thoại AI
    final at = DateTime.now().millisecondsSinceEpoch;
    await _write(userId, 'ai_conversations', '$at', {
      'scenario': scenarioId,
      'userText': userText,
      'aiReply': aiReply,
      'correction': correction,
      'score': score,
      'provider': provider,
      'createdAtMs': at,
    });
  }

  // ------------------------------------------------------------------ nội bộ

  Future<void> _write(int userId, String sub, String docId,
      Map<String, dynamic> data) async {
    if (userId == 0) return;
    final fs = FirebaseService.instance;
    final uid = fs.currentUid;
    final db = fs.firestore;
    if (!fs.isReady || uid == null || db == null) {
      await _enqueue(userId, sub, docId, data);
      return;
    }
    try {
      await _send(db, uid, sub, docId, data);
    } catch (e, st) {
      logError('HistorySyncService.$sub', e, st);
      await _enqueue(userId, sub, docId, data);
    }
  }

  Future<void> _send(FirebaseFirestore db, String uid, String sub, String docId,
      Map<String, dynamic> data) {
    return db
        .collection('users')
        .doc(uid)
        .collection(sub)
        .doc(docId)
        .set({...data, 'createdAt': FieldValue.serverTimestamp()})
        .timeout(const Duration(seconds: 8));
  }

  Future<List<Map<String, dynamic>>> _readOutbox() async {
    final raw = (await SharedPreferences.getInstance()).getString(_kOutboxKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          Map<String, dynamic>.from(e as Map)
      ];
    } catch (e, st) {
      logError('HistorySyncService._readOutbox', e, st);
      return [];
    }
  }

  Future<void> _writeOutbox(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    if (items.isEmpty) {
      await prefs.remove(_kOutboxKey);
    } else {
      await prefs.setString(_kOutboxKey, jsonEncode(items));
    }
  }

  Future<void> _enqueue(
      int userId, String sub, String docId, Map<String, dynamic> data) async {
    final items = await _readOutbox();
    if (items.any((e) => e['id'] == docId && e['sub'] == sub)) return;
    items.add({'userId': userId, 'sub': sub, 'id': docId, 'data': data});
    while (items.length > _maxOutbox) {
      items.removeAt(0); // bỏ bản ghi cũ nhất để hàng đợi không phình ra mãi
    }
    await _writeOutbox(items);
  }

  /// Số bản ghi đang chờ gửi.
  Future<int> pendingCount() async => (await _readOutbox()).length;

  /// Gửi lại các bản ghi đang chờ của người dùng cục bộ [localUserId].
  /// Gọi sau khi đồng bộ hồ sơ thành công.
  Future<void> flushOutbox(int localUserId) async {
    if (_flushing) return;
    final fs = FirebaseService.instance;
    final uid = fs.currentUid;
    final db = fs.firestore;
    if (!fs.isReady || uid == null || db == null) return;
    _flushing = true;
    try {
      final items = await _readOutbox();
      if (items.isEmpty) return;
      final remaining = <Map<String, dynamic>>[];
      for (var i = 0; i < items.length; i++) {
        final it = items[i];
        if (it['userId'] != localUserId) {
          remaining.add(it);
          continue;
        }
        try {
          await _send(db, uid, it['sub'] as String, it['id'] as String,
              Map<String, dynamic>.from(it['data'] as Map));
        } catch (e, st) {
          logError('HistorySyncService.flushOutbox', e, st);
          remaining.addAll(items.sublist(i)); // giữ lại phần còn lại, thử lần sau
          break;
        }
      }
      await _writeOutbox(remaining);
    } finally {
      _flushing = false;
    }
  }

  /// Xóa hàng đợi của một tài khoản (khi xóa tài khoản).
  Future<void> clearOutboxFor(int localUserId) async {
    final items = await _readOutbox();
    await _writeOutbox(
        items.where((e) => e['userId'] != localUserId).toList());
  }
}
