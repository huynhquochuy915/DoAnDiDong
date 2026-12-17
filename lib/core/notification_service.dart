import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'logger.dart';

/// Nhắc học hằng ngày bằng thông báo trên máy (local notification).
/// Không cần mạng, không cần server.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const int _dailyId = 1;
  static const int _testId = 2;
  static const String _title = 'Đến giờ luyện tiếng Anh rồi!';
  static const String _body = 'Pip đang chờ bạn học bài hằng ngày. Giữ chuỗi ngày học nào!';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'study_reminder',
      'Study reminders',
      channelDescription: 'Daily reminder to practise English',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  /// Khởi tạo plugin và múi giờ (chỉ làm một lần)
  Future<bool> init() async {
    if (_ready) return true;
    if (kIsWeb) return false;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (e, st) {
        logError('notification_service', e, st);
        // không đọc được múi giờ máy thì dùng giờ Việt Nam
        tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // iOS bắt buộc phải có cấu hình Darwin, nếu thiếu thì initialize() báo lỗi
          // và nhắc học không hoạt động trên iPhone. Quyền được xin riêng ở requestPermission().
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e, st) {
      logError('notification_service', e, st);
      _ready = false;
    }
    return _ready;
  }

  /// Xin quyền hiện thông báo (Android 13 trở lên sẽ hiện hộp thoại)
  Future<bool> requestPermission() async {
    if (!await init()) return false;
    try {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        // iPhone: hiện hộp thoại xin quyền thông báo
        return await ios.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true; // null: bản Android cũ không cần xin quyền
    } catch (e, st) {
      logError('notification_service', e, st);
      return false;
    }
  }

  /// Đặt thông báo lặp lại mỗi ngày vào [hour]:[minute].
  /// Dùng chế độ "inexact" nên không cần quyền báo thức chính xác (có thể lệch vài phút).
  Future<bool> scheduleDaily(int hour, int minute) async {
    if (!await init()) return false;
    try {
      await _plugin.cancel(id: _dailyId);
      final now = tz.TZDateTime.now(tz.local);
      var first = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: _dailyId,
        title: _title,
        body: _body,
        scheduledDate: first,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (e, st) {
      logError('notification_service', e, st);
      return false;
    }
  }

  Future<void> cancelDaily() async {
    if (!await init()) return;
    try {
      await _plugin.cancel(id: _dailyId);
    } catch (e, st) {
      logError('notification_service.cancelDaily', e, st);
    }
  }

  /// Hiện thông báo ngay lập tức (để thử và để demo)
  Future<bool> showNow() async {
    if (!await init()) return false;
    try {
      await _plugin.show(
        id: _testId,
        title: _title,
        body: _body,
        notificationDetails: _details,
      );
      return true;
    } catch (e, st) {
      logError('notification_service', e, st);
      return false;
    }
  }
}
