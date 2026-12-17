import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../core/logger.dart';

/// Firebase Crashlytics (chỉ Android/iOS). Việc thu thập mặc định TẮT (AndroidManifest,
/// Info.plist) và chỉ bật khi người dùng đồng ý, theo lựa chọn lưu ở TelemetryService.
/// Crashlytics luôn dùng app Firebase mặc định, nên [init] phải chạy sau FirebaseService.
class CrashReporter {
  CrashReporter._();
  static final CrashReporter instance = CrashReporter._();

  bool _ready = false;
  bool _consent = false;

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init({required bool consent}) async {
    if (!supported) return;
    try {
      final c = FirebaseCrashlytics.instance; // ném lỗi nếu chưa có app mặc định
      await c.setCrashlyticsCollectionEnabled(consent);
      if (!consent) await c.deleteUnsentReports();
      _consent = consent;
      _ready = true;
    } catch (e, st) {
      logError('CrashReporter.init', e, st);
    }
  }

  Future<void> setConsent(bool allow) async {
    if (!_ready || allow == _consent) return;
    _consent = allow;
    try {
      final c = FirebaseCrashlytics.instance;
      // Xóa báo cáo tích lại lúc chưa được đồng ý trước khi bật hoặc sau khi tắt
      await c.deleteUnsentReports();
      await c.setCrashlyticsCollectionEnabled(allow);
    } catch (e, st) {
      logError('CrashReporter.setConsent', e, st);
    }
  }

  void record(Object error, StackTrace? stack,
      {String context = '', bool fatal = false}) {
    if (!_ready || !_consent) return;
    unawaited(FirebaseCrashlytics.instance
        .recordError(error, stack,
            reason: context, fatal: fatal, printDetails: false)
        .catchError((Object e) => debugPrint('CrashReporter.record: $e')));
  }
}
