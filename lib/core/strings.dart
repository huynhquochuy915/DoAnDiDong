/// Thông báo giao diện bằng tiếng Việt, gom một chỗ để thống nhất ngôn ngữ.
class S {
  S._();

  static const wrongCredentials = 'Sai email hoặc mật khẩu.';
  static const emailTaken =
      'Email này đã được đăng ký. Hãy chuyển sang Đăng nhập.';
  static const loadFailed = 'Không đọc được dữ liệu. Vui lòng thử lại.';
  static const weakPassword = 'Mật khẩu quá yếu, vui lòng dùng ít nhất 6 ký tự.';
  static const invalidEmail = 'Địa chỉ email không hợp lệ.';

  static const syncing = 'Đang đồng bộ...';
  static const syncFailed = 'Đồng bộ thất bại, sẽ thử lại.';
  static const notSignedInCloud =
      'Chưa đăng nhập đám mây: dữ liệu đang lưu trên máy.';
  static const offlineBackup =
      'Đã lưu bản sao trên máy. Kết nối Firebase để đồng bộ.';
  static const aiOffline = 'AI đang ngoại tuyến · câu trả lời soạn sẵn';

  static String synced(int xp, int cards) =>
      'Đã đồng bộ ($xp XP · $cards thẻ từ vựng)';
  static String restored(int xp, int cards) =>
      'Đã khôi phục $xp XP và $cards thẻ từ vựng từ đám mây';
}
