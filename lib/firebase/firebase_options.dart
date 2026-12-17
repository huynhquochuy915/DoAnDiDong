import 'dart:convert';

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Cấu hình Firebase thật (FlutterFire) cho dự án `hoctienganh-nhom9`.
///
/// Đã tích hợp sẵn cấu hình cho cả Web và Android từ Firebase Console.
/// Vẫn hỗ trợ tùy chỉnh nhanh ngay trong app tại:
/// Profile -> Settings -> Firebase Cloud Sync -> Firebase Config.
class DefaultFirebaseOptions {
  static const String _placeholder = 'YOUR_';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return ios;
      case TargetPlatform.windows:
        return web;
      case TargetPlatform.linux:
        return web;
      default:
        return web;
    }
  }

  /// Cấu hình Firebase cho Web/Windows/Linux (dự án `hoctienganh-nhom9`).
  /// Lấy từ app Web đã đăng ký trong Firebase Console.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: String.fromEnvironment(
      'FIREBASE_WEB_API_KEY',
      defaultValue: 'AIzaSyCIOFT1V-wk8koQPXsFGRxuX7wQ4E7MFvA',
    ),
    appId: String.fromEnvironment(
      'FIREBASE_WEB_APP_ID',
      defaultValue: '1:940724559736:web:129336c8753541513a728d',
    ),
    messagingSenderId: String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
      defaultValue: '940724559736',
    ),
    projectId: String.fromEnvironment(
      'FIREBASE_PROJECT_ID',
      defaultValue: 'hoctienganh-nhom9',
    ),
    authDomain: String.fromEnvironment(
      'FIREBASE_AUTH_DOMAIN',
      defaultValue: 'hoctienganh-nhom9.firebaseapp.com',
    ),
    storageBucket: String.fromEnvironment(
      'FIREBASE_STORAGE_BUCKET',
      defaultValue: 'hoctienganh-nhom9.firebasestorage.app',
    ),
    measurementId: String.fromEnvironment(
      'FIREBASE_MEASUREMENT_ID',
      defaultValue: 'G-5Q3CEKQ7MT',
    ),
  );

  /// Cấu hình Firebase Android App (`hoctienganh-nhom9`).
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: String.fromEnvironment(
      'FIREBASE_ANDROID_API_KEY',
      defaultValue: 'AIzaSyAWbkGfk7MSfn9EK1WLspRTUyb71rNSVIs',
    ),
    appId: String.fromEnvironment(
      'FIREBASE_ANDROID_APP_ID',
      defaultValue: '1:940724559736:android:cf0953950dacb5423a728d',
    ),
    messagingSenderId: String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
      defaultValue: '940724559736',
    ),
    projectId: String.fromEnvironment(
      'FIREBASE_PROJECT_ID',
      defaultValue: 'hoctienganh-nhom9',
    ),
    storageBucket: String.fromEnvironment(
      'FIREBASE_STORAGE_BUCKET',
      defaultValue: 'hoctienganh-nhom9.firebasestorage.app',
    ),
  );

  /// Cấu hình Firebase cho iOS/macOS (dự án `hoctienganh-nhom9`).
  /// Lấy từ GoogleService-Info.plist của app iOS (bundle id `vn.edu.huit.nhom9.hoctienganh`).
  /// Có thể ghi đè bằng `--dart-define=FIREBASE_IOS_APP_ID=...` và `FIREBASE_IOS_API_KEY=...`.
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: String.fromEnvironment(
      'FIREBASE_IOS_API_KEY',
      defaultValue: 'AIzaSyDAO8Yfxj9W_0v9nM84298pnEuItlRl2bk',
    ),
    appId: String.fromEnvironment(
      'FIREBASE_IOS_APP_ID',
      defaultValue: '1:940724559736:ios:da3803c0ecf76a4a3a728d',
    ),
    messagingSenderId: String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
      defaultValue: '940724559736',
    ),
    projectId: String.fromEnvironment(
      'FIREBASE_PROJECT_ID',
      defaultValue: 'hoctienganh-nhom9',
    ),
    storageBucket: String.fromEnvironment(
      'FIREBASE_STORAGE_BUCKET',
      defaultValue: 'hoctienganh-nhom9.firebasestorage.app',
    ),
    iosBundleId: 'vn.edu.huit.nhom9.hoctienganh',
  );

  /// Kiểm tra một [FirebaseOptions] đã có thông số thật hay vẫn là placeholder.
  static bool isValidOptions(FirebaseOptions? o) {
    if (o == null) return false;
    bool valid(String s) =>
        s.trim().isNotEmpty && !s.trim().startsWith(_placeholder);
    return valid(o.apiKey) &&
        valid(o.appId) &&
        valid(o.messagingSenderId) &&
        valid(o.projectId);
  }

  static bool get isConfigured => isValidOptions(currentPlatform);

  /// Chuyển [FirebaseOptions] sang Map để lưu vào SharedPreferences.
  static Map<String, String> toMap(FirebaseOptions o) => {
        'apiKey': o.apiKey,
        'appId': o.appId,
        'messagingSenderId': o.messagingSenderId,
        'projectId': o.projectId,
        if ((o.authDomain ?? '').isNotEmpty) 'authDomain': o.authDomain!,
        if ((o.storageBucket ?? '').isNotEmpty)
          'storageBucket': o.storageBucket!,
      };

  /// Tạo [FirebaseOptions] từ Map đã lưu.
  static FirebaseOptions? fromMap(Map<String, dynamic> m) {
    String read(String k) => (m[k] as String?)?.trim() ?? '';
    final apiKey = read('apiKey');
    final appId = read('appId');
    final senderId = read('messagingSenderId');
    final projectId = read('projectId');
    if (apiKey.isEmpty ||
        appId.isEmpty ||
        senderId.isEmpty ||
        projectId.isEmpty) {
      return null;
    }
    final authDomain = read('authDomain');
    final storageBucket = read('storageBucket');
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: senderId,
      projectId: projectId,
      authDomain: authDomain.isEmpty ? '$projectId.firebaseapp.com' : authDomain,
      storageBucket: storageBucket.isEmpty
          ? '$projectId.firebasestorage.app'
          : storageBucket,
    );
  }

  /// Tự động trích xuất cấu hình từ JSON hoặc đoạn JS `const firebaseConfig = { ... }`
  /// copy trực tiếp từ Firebase Console.
  static FirebaseOptions? parseFirebaseConfigText(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // 1. Thử parse JSON thuần trước
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        final opts = fromMap(decoded);
        if (isValidOptions(opts)) return opts;
      }
    } catch (_) {}

    // 2. Parse đoạn JS object literal: apiKey: "...", projectId: '...'
    String extract(String key) {
      final re = RegExp(
        '["\']?$key["\']?\\s*:\\s*["\']([^"\']+)["\']',
        caseSensitive: false,
      );
      return re.firstMatch(trimmed)?.group(1)?.trim() ?? '';
    }

    final map = <String, dynamic>{
      'apiKey': extract('apiKey'),
      'appId': extract('appId'),
      'messagingSenderId': extract('messagingSenderId'),
      'projectId': extract('projectId'),
      'authDomain': extract('authDomain'),
      'storageBucket': extract('storageBucket'),
    };
    final opts = fromMap(map);
    return isValidOptions(opts) ? opts : null;
  }
}
