import 'dart:ui' show PointerDeviceKind;

import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'core/theme.dart';
import 'firebase/firebase_service.dart';
import 'screens/root_screen.dart';
import 'services/crash_reporter.dart';
import 'services/telemetry_service.dart';

/// Cho phép kéo cuộn ngang/dọc mượt mà bằng cả chuột (Web/Desktop) lẫn cảm ứng (Mobile).
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.unknown,
      };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // PBKDF2 chạy bằng mã native trên Android/iOS (nhanh hơn nhiều so với Dart thuần)
  FlutterCryptography.enable();
  if (kIsWeb) {
    // Cho phép toàn bộ 14 bảng SQLite (DatabaseHelper) chạy đầy đủ trên trình duyệt Web
    databaseFactory = databaseFactoryFfiWeb;
  }
  // Ghi lại lỗi chưa xử lý (chỉ gửi đi khi người dùng đồng ý, xem TelemetryService)
  await TelemetryService.instance.init();
  await FirebaseService.instance.init();
  // Sau Firebase: Crashlytics cần app mặc định
  await CrashReporter.instance
      .init(consent: TelemetryService.instance.enabled);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: appName,
        scrollBehavior: const _AppScrollBehavior(),
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: C.cream,
          colorScheme: ColorScheme.fromSeed(seedColor: C.primary),
          textTheme: ThemeData.light()
              .textTheme
              .apply(bodyColor: C.ink, displayColor: C.ink),
        ),
        // Tôn trọng cỡ chữ hệ thống (người dùng khó nhìn) nhưng giới hạn 130% để giao diện không vỡ
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
                textScaler:
                    mq.textScaler.clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3)),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const RootScreen(),
      );
}
