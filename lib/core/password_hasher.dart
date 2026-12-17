import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';

/// Một nơi duy nhất chuẩn hóa email (DatabaseHelper, FirebaseService, RootScreen).
String normalizeEmail(String email) => email.trim().toLowerCase();

/// Băm mật khẩu bằng PBKDF2-HMAC-SHA256 + salt ngẫu nhiên riêng cho từng người dùng.
/// Định dạng lưu trong cột `matKhauHash`:
///   pbkdf2-sha256:<iterations>:<saltBase64>:<hashBase64>
/// Hash SHA-256 kiểu cũ (`sha256("email:password")`) vẫn được chấp nhận khi đăng nhập
/// và được băm lại tự động sang PBKDF2 (xem [needsRehash]).
class PasswordHasher {
  PasswordHasher._();

  /// Số vòng lặp PBKDF2. Có thể hạ thấp trong unit test để chạy nhanh.
  static int iterations = 100000;
  static const String _prefix = 'pbkdf2-sha256';

  static Future<String> hash(String password) async {
    final salt = _randomBytes(16);
    final dk = await _derive(password, salt, iterations);
    return '$_prefix:$iterations:${base64.encode(salt)}:${base64.encode(dk)}';
  }

  /// [email] chỉ dùng để kiểm tra hash SHA-256 cũ (tài khoản tạo trước khi nâng cấp).
  static Future<bool> verify(
    String password,
    String stored, {
    required String email,
  }) async {
    if (stored.startsWith('$_prefix:')) {
      final p = stored.split(':');
      if (p.length != 4) return false;
      final iter = int.tryParse(p[1]);
      if (iter == null || iter <= 0) return false;
      try {
        final actual = await _derive(password, base64.decode(p[2]), iter);
        return _constantTimeEquals(actual, base64.decode(p[3]));
      } on FormatException {
        return false;
      }
    }
    // Hash kiểu cũ: sha256("email:password")
    final legacy = sha256
        .convert(utf8.encode('${normalizeEmail(email)}:$password'))
        .toString();
    return _constantTimeEquals(utf8.encode(legacy), utf8.encode(stored));
  }

  /// true nếu hash đang là kiểu cũ / ít vòng lặp -> băm lại sau lần đăng nhập thành công.
  static bool needsRehash(String stored) {
    if (!stored.startsWith('$_prefix:')) return true;
    final parts = stored.split(':');
    final iter = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return iter < iterations;
  }

  static Future<List<int>> _derive(
    String password,
    List<int> salt,
    int iterations,
  ) async {
    final algo = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await algo.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return key.extractBytes();
  }

  static List<int> _randomBytes(int n) {
    final r = Random.secure();
    return List<int>.generate(n, (_) => r.nextInt(256));
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
