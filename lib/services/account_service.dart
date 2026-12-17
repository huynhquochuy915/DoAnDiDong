import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/logger.dart';
import '../core/password_hasher.dart';
import '../database/database_helper.dart';
import '../firebase/firebase_service.dart';
import 'history_sync_service.dart';
import 'leaderboard_service.dart';
import 'telemetry_service.dart';

/// Kết quả một thao tác tài khoản, kèm thông báo tiếng Việt hiển thị cho người dùng.
class AccountOutcome {
  final bool ok;
  final String message;
  const AccountOutcome(this.ok, this.message);
}

/// Quản lý tài khoản: quên mật khẩu, xác thực email, đổi mật khẩu, xóa tài khoản.
/// Làm việc đồng thời với Firebase Auth/Firestore (nếu đã đăng nhập đám mây) và SQLite.
class AccountService {
  AccountService._();
  static final AccountService instance = AccountService._();

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Các thư mục con dưới `users/{uid}` cần xóa khi xóa tài khoản.
  static const subcollections = [
    'vocab_cards',
    'lesson_history',
    'test_results',
    'speaking_history',
    'ai_conversations',
  ];

  User? get _cloudUser => FirebaseService.instance.auth?.currentUser;

  /// Đang đăng nhập Firebase Auth hay chưa.
  bool get hasCloudSession => _cloudUser != null;

  /// Email đã xác thực chưa (dùng giá trị đang có, chưa gọi mạng).
  bool get emailVerified => _cloudUser?.emailVerified ?? false;

  static String messageFor(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Địa chỉ email không hợp lệ.';
      case 'user-not-found':
        return 'Không tìm thấy tài khoản với email này.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Mật khẩu hiện tại không đúng.';
      case 'weak-password':
        return 'Mật khẩu mới quá yếu, cần tối thiểu 6 ký tự.';
      case 'requires-recent-login':
        return 'Vì lý do bảo mật, hãy đăng xuất, đăng nhập lại rồi thử lại.';
      case 'too-many-requests':
        return 'Bạn thử quá nhiều lần. Vui lòng đợi ít phút rồi thử lại.';
      case 'network-request-failed':
        return 'Không có kết nối mạng. Vui lòng kiểm tra Internet rồi thử lại.';
      default:
        return 'Có lỗi xảy ra (${e.code}). Vui lòng thử lại.';
    }
  }

  static const _noNetwork =
      'Kết nối quá lâu hoặc không có mạng. Vui lòng thử lại.';

  /// Gửi email đặt lại mật khẩu (không cần đăng nhập).
  Future<AccountOutcome> sendPasswordReset(String email) async {
    final mail = normalizeEmail(email);
    if (!_emailRe.hasMatch(mail)) {
      return const AccountOutcome(false, 'Nhập email hợp lệ, ví dụ ten@example.com.');
    }
    final fs = FirebaseService.instance;
    if (!fs.isReady) await fs.init();
    final auth = fs.auth;
    if (auth == null) {
      return const AccountOutcome(
          false, 'Chưa kết nối được máy chủ. Hãy kiểm tra mạng rồi thử lại.');
    }
    try {
      await auth.sendPasswordResetEmail(email: mail).timeout(const Duration(seconds: 10));
      return const AccountOutcome(true,
          'Nếu email này đã đăng ký, một liên kết đặt lại mật khẩu đã được gửi. Hãy kiểm tra cả thư rác.');
    } on FirebaseAuthException catch (e, st) {
      logError('AccountService.sendPasswordReset', e, st);
      return AccountOutcome(false, messageFor(e));
    } on TimeoutException {
      return const AccountOutcome(false, _noNetwork);
    }
  }

  /// Gửi email xác thực cho tài khoản đang đăng nhập.
  Future<AccountOutcome> sendVerificationEmail() async {
    final user = _cloudUser;
    if (user == null) {
      return const AccountOutcome(
          false, 'Cần đăng nhập đám mây (có mạng) để gửi email xác thực.');
    }
    try {
      await user.sendEmailVerification().timeout(const Duration(seconds: 10));
      return AccountOutcome(true, 'Đã gửi email xác thực tới ${user.email ?? 'bạn'}.');
    } on FirebaseAuthException catch (e, st) {
      logError('AccountService.sendVerificationEmail', e, st);
      return AccountOutcome(false, messageFor(e));
    } on TimeoutException {
      return const AccountOutcome(false, _noNetwork);
    }
  }

  /// Tải lại trạng thái từ máy chủ rồi trả về email đã xác thực hay chưa.
  Future<bool> refreshEmailVerified() async {
    final user = _cloudUser;
    if (user == null) return false;
    try {
      await user.reload().timeout(const Duration(seconds: 8));
    } catch (e, st) {
      logError('AccountService.refreshEmailVerified', e, st);
    }
    return FirebaseService.instance.auth?.currentUser?.emailVerified ?? false;
  }

  /// Đổi mật khẩu: kiểm tra mật khẩu cũ, đổi trên Firebase Auth (nếu đang đăng nhập đám mây)
  /// rồi mới đổi trong SQLite để hai nơi luôn khớp nhau.
  Future<AccountOutcome> changePassword({
    required int userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 6) {
      return const AccountOutcome(false, 'Mật khẩu mới cần tối thiểu 6 ký tự.');
    }
    if (newPassword == oldPassword) {
      return const AccountOutcome(false, 'Mật khẩu mới phải khác mật khẩu hiện tại.');
    }
    final db = DatabaseHelper.instance;
    if (!await db.verifyPassword(userId, oldPassword)) {
      return const AccountOutcome(false, 'Mật khẩu hiện tại không đúng.');
    }
    final user = _cloudUser;
    if (user != null && user.email != null) {
      try {
        await user
            .reauthenticateWithCredential(EmailAuthProvider.credential(
                email: user.email!, password: oldPassword))
            .timeout(const Duration(seconds: 10));
        await user.updatePassword(newPassword).timeout(const Duration(seconds: 10));
      } on FirebaseAuthException catch (e, st) {
        logError('AccountService.changePassword', e, st);
        return AccountOutcome(false, messageFor(e));
      } on TimeoutException {
        return const AccountOutcome(false, _noNetwork);
      }
    }
    await db.updatePassword(userId, newPassword);
    TelemetryService.instance.logEvent('password_changed');
    return AccountOutcome(
        true,
        user != null
            ? 'Đã đổi mật khẩu.'
            : 'Đã đổi mật khẩu trên máy này (chưa đăng nhập đám mây).');
  }

  /// Xóa tài khoản: dữ liệu trên Firestore, tài khoản Firebase Auth và dữ liệu trong SQLite.
  /// Báo cáo lỗi ẩn danh (collection `telemetry`) không xóa được từ ứng dụng.
  Future<AccountOutcome> deleteAccount({
    required int userId,
    required String password,
  }) async {
    final db = DatabaseHelper.instance;
    if (!await db.verifyPassword(userId, password)) {
      return const AccountOutcome(false, 'Mật khẩu không đúng.');
    }
    final user = _cloudUser;
    final firestore = FirebaseService.instance.firestore;
    if (user != null && firestore != null) {
      try {
        if (user.email != null) {
          await user
              .reauthenticateWithCredential(EmailAuthProvider.credential(
                  email: user.email!, password: password))
              .timeout(const Duration(seconds: 10));
        }
        final uid = user.uid;
        LeaderboardService.instance.cancelRetry();
        for (final sub in subcollections) {
          await _deleteCollection(
              firestore, firestore.collection('users').doc(uid).collection(sub));
        }
        await firestore.collection('users').doc(uid).delete();
        await firestore.collection('leaderboard').doc(uid).delete();
        await user.delete();
      } on FirebaseAuthException catch (e, st) {
        logError('AccountService.deleteAccount.auth', e, st);
        return AccountOutcome(false, messageFor(e));
      } on FirebaseException catch (e, st) {
        logError('AccountService.deleteAccount.firestore', e, st);
        return AccountOutcome(
            false, 'Không xóa được dữ liệu trên đám mây (${e.code}). Hãy thử lại khi có mạng.');
      } on TimeoutException {
        return const AccountOutcome(false, _noNetwork);
      }
    }
    TelemetryService.instance.logEvent('account_deleted');
    await HistorySyncService.instance.clearOutboxFor(userId);
    await db.deleteAccount(userId);
    return const AccountOutcome(true, 'Đã xóa tài khoản và toàn bộ dữ liệu học.');
  }

  /// Xóa từng đợt tối đa 300 document cho tới khi thư mục trống.
  Future<void> _deleteCollection(
      FirebaseFirestore db, CollectionReference<Map<String, dynamic>> col) async {
    while (true) {
      final snap = await col.limit(300).get().timeout(const Duration(seconds: 15));
      if (snap.docs.isEmpty) return;
      final batch = db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit().timeout(const Duration(seconds: 15));
    }
  }
}
