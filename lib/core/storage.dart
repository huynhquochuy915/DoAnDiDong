import '../database/database_helper.dart';
import '../firebase/firebase_service.dart';
import '../models/app_state.dart';
import 'logger.dart';

/// Lưu và đọc tiến độ học bằng SQLite (hoạt động cả khi không có mạng),
/// đồng thời tự động đồng bộ nền lên Firebase Cloud Firestore khi đã kết nối.
/// Giữ nguyên hai hàm load/save để RootScreen không phải đổi cách gọi.
class Storage {
  /// Đọc trạng thái của người đang đăng nhập; chưa có ai thì trả về trạng thái mặc định.
  static Future<AppState> load() async {
    try {
      final s = await DatabaseHelper.instance.loadActiveState();
      if (s != null) return s;
    } catch (e, st) {
      logError('storage.load', e, st);
    }
    return AppState.initial();
  }

  static Future<void> save(AppState s) async {
    await DatabaseHelper.instance.saveState(s);
    FirebaseService.instance.scheduleAutoSync(s);
  }
}
