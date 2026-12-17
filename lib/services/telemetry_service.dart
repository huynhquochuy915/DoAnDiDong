import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase/firebase_service.dart';
import 'crash_reporter.dart';

/// Phiên bản ứng dụng ghi kèm mỗi báo cáo (khớp `version:` trong pubspec.yaml).
const String appVersionName = '1.0.0';

/// Lọc thuộc tính sự kiện: chỉ giữ chuỗi/số/bool, cắt ngắn và giới hạn số khóa
/// để không vô tình gửi dữ liệu lớn hoặc dữ liệu nhạy cảm.
Map<String, Object> sanitizeProps(Map<String, Object?> props,
    {int maxKeys = 8, int maxLen = 200}) {
  final out = <String, Object>{};
  for (final e in props.entries) {
    if (out.length >= maxKeys) break;
    final v = e.value;
    if (v is bool || v is num) {
      out[e.key] = v as Object;
    } else if (v != null) {
      final t = v.toString();
      out[e.key] = t.length > maxLen ? t.substring(0, maxLen) : t;
    }
  }
  return out;
}

/// Theo dõi lỗi và hành vi sử dụng (chỉ khi người dùng đồng ý).
///
/// - Lỗi chưa được xử lý (FlutterError, lỗi bất đồng bộ) và các sự kiện chính
///   (đăng nhập, hoàn thành bài, ...) được xếp hàng rồi gửi theo lô lên Firestore
///   (collection `telemetry`, chỉ cho tạo, không cho đọc từ ứng dụng).
/// - Không gửi email, tên, mật khẩu hay nội dung hội thoại. Chỉ gắn với mã tài khoản.
/// - Trên Android/iOS, lỗi cũng được chuyển sang Firebase Crashlytics (xem CrashReporter);
///   cùng một lựa chọn đồng ý điều khiển cả hai.
class TelemetryService {
  TelemetryService._();
  static final TelemetryService instance = TelemetryService._();

  static const _kConsentKey = 'telemetry_consent_v1'; // 'yes' | 'no'
  static const _maxQueue = 100;
  static const _batchSize = 20;

  bool _enabled = false;
  bool _answered = false;
  final List<Map<String, dynamic>> _queue = [];
  final Map<String, int> _recentErrors = {};
  Timer? _timer;

  bool get enabled => _enabled;

  /// Số bản ghi đang chờ gửi (dùng trong test).
  @visibleForTesting
  int get queueLength => _queue.length;

  /// Người dùng đã trả lời hộp thoại đồng ý chưa.
  bool get answered => _answered;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_kConsentKey);
    _answered = v != null;
    _enabled = v == 'yes';
    installGlobalHandlers();
  }

  Future<void> setConsent(bool allow) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kConsentKey, allow ? 'yes' : 'no');
    _answered = true;
    _enabled = allow;
    if (!allow) _queue.clear();
    await CrashReporter.instance.setConsent(allow);
  }

  /// Ghi lại lỗi chưa xử lý trước khi chuyển tiếp cho Flutter.
  void installGlobalHandlers() {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      recordError(details.exception, details.stack,
          context: details.library ?? 'flutter');
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('[UNHANDLED] $error\n$stack');
      recordError(error, stack, context: 'platform', fatal: true);
      return true;
    };
  }

  /// Ghi một sự kiện sử dụng, ví dụ `logEvent('lesson_complete', {'lesson': 3})`.
  void logEvent(String name, [Map<String, Object?> props = const {}]) {
    _push('event', name, sanitizeProps(props));
  }

  /// Ghi một lỗi (tự bỏ qua lỗi trùng lặp trong 5 phút).
  void recordError(Object error, StackTrace? stack,
      {String context = '', bool fatal = false}) {
    if (!_enabled) return;
    final msg = error.toString();
    final key = '$context|${error.runtimeType}|${msg.hashCode}';
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _recentErrors[key];
    if (last != null && now - last < 5 * 60 * 1000) return;
    _recentErrors[key] = now;
    CrashReporter.instance
        .record(error, stack, context: context, fatal: fatal);
    final lines = (stack?.toString() ?? '').split('\n').take(8).join('\n');
    _push(
      'error',
      error.runtimeType.toString(),
      sanitizeProps({
        'message': msg,
        'stack': lines,
        'context': context,
        'fatal': fatal,
      }, maxLen: 800),
    );
  }

  void _push(String type, String name, Map<String, Object> props) {
    if (!_enabled) return;
    _queue.add({
      'type': type,
      'name': name.length > 100 ? name.substring(0, 100) : name,
      'props': props,
      'appVersion': appVersionName,
      'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
    });
    while (_queue.length > _maxQueue) {
      _queue.removeAt(0);
    }
    if (_queue.length >= 10) {
      unawaited(flush());
    } else {
      _timer ??= Timer(const Duration(seconds: 20), () {
        _timer = null;
        unawaited(flush());
      });
    }
  }

  /// Gửi các bản ghi đang chờ. Chưa đăng nhập cloud hoặc lỗi mạng thì giữ lại thử sau.
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    if (!_enabled || _queue.isEmpty) return;
    final fs = FirebaseService.instance;
    final uid = fs.currentUid;
    final db = fs.firestore;
    if (!fs.isReady || uid == null || db == null) return;
    final take = _queue.take(_batchSize).toList();
    _queue.removeRange(0, take.length);
    try {
      final batch = db.batch();
      for (final e in take) {
        batch.set(db.collection('telemetry').doc(), {
          ...e,
          'uid': uid,
          'at': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit().timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('TelemetryService.flush: $e');
      _queue.insertAll(0, take); // gửi lại lần sau
      while (_queue.length > _maxQueue) {
        _queue.removeLast();
      }
    }
  }

  /// Hộp thoại xin phép lần đầu. Không hiện lại nếu người dùng đã trả lời.
  Future<void> askConsentIfNeeded(BuildContext context) async {
    if (_answered) return;
    final allow = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Giúp cải thiện ứng dụng?'),
        content: const Text(
            'Ứng dụng có thể gửi báo cáo lỗi và thống kê sử dụng cơ bản '
            '(ví dụ: đã hoàn thành một bài học) để nhóm sửa lỗi nhanh hơn.\n\n'
            'Trên Android và iOS, báo cáo lỗi còn được gửi tới Firebase Crashlytics '
            'kèm dòng máy và phiên bản hệ điều hành. Ứng dụng không chủ động '
            'đính kèm tên, email, mật khẩu hay nội dung hội thoại. Bạn có thể tắt bất cứ lúc nào trong '
            'Hồ sơ → Cài đặt → Quyền riêng tư.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Không, cảm ơn')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Đồng ý')),
        ],
      ),
    );
    await setConsent(allow ?? false);
  }
}
