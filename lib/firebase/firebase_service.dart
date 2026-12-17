import 'dart:async';
import 'dart:convert';
import '../database/database_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/logger.dart';
import '../core/password_hasher.dart';
import '../data/merge.dart';
import '../services/history_sync_service.dart';
import '../services/leaderboard_service.dart';
import '../models/app_state.dart';
import '../models/prefs.dart';
import '../models/vocab_card.dart';
import 'firebase_options.dart';
import '../data/learning_tracks.dart';

// LeaderboardEntry nằm trong services/leaderboard_service.dart; export lại để chỗ gọi cũ không phải đổi import.
export '../services/leaderboard_service.dart' show LeaderboardEntry;

/// Trạng thái kết nối Firebase Cloud Sync.
enum FirebaseConnectionState {
  notConfigured,
  connecting,
  connected,
  syncing,
  error,
}

/// Thông tin trạng thái hiển thị trên giao diện Settings -> Firebase Cloud Sync.
class FirebaseSyncStatus {
  final FirebaseConnectionState state;
  final String projectId;
  final String cloudEmail;
  final String cloudUid;
  final DateTime? lastSyncedAt;
  final String message;
  final int syncedCardsCount;

  const FirebaseSyncStatus({
    this.state = FirebaseConnectionState.notConfigured,
    this.projectId = '',
    this.cloudEmail = '',
    this.cloudUid = '',
    this.lastSyncedAt,
    this.message = 'Offline-First SQLite active · Ready to connect Firebase',
    this.syncedCardsCount = 0,
  });

  bool get isConnected =>
      state == FirebaseConnectionState.connected ||
      state == FirebaseConnectionState.syncing;

  FirebaseSyncStatus copyWith({
    FirebaseConnectionState? state,
    String? projectId,
    String? cloudEmail,
    String? cloudUid,
    DateTime? lastSyncedAt,
    String? message,
    int? syncedCardsCount,
  }) =>
      FirebaseSyncStatus(
        state: state ?? this.state,
        projectId: projectId ?? this.projectId,
        cloudEmail: cloudEmail ?? this.cloudEmail,
        cloudUid: cloudUid ?? this.cloudUid,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        message: message ?? this.message,
        syncedCardsCount: syncedCardsCount ?? this.syncedCardsCount,
      );
}

/// Kết quả một thao tác đồng bộ thủ công.
class FirebaseSyncResult {
  final bool ok;
  final String message;
  const FirebaseSyncResult(this.ok, this.message);
}

/// Lỗi đăng nhập đám mây có thông báo tiếng Việt rõ ràng.
class CloudLoginException implements Exception {
  final String message;
  const CloudLoginException(this.message);
  @override
  String toString() => message;
}

/// Bản ghi lịch sử hoàn thành bài học lưu trên Cloud Firestore.
class CloudLessonHistoryItem {
  final int baiHocId;
  final String ngay;
  final int thoiGianGiay;
  final int xpNhan;
  final int soCauDung;
  final int soCauSai;
  final bool hoanHao;

  const CloudLessonHistoryItem({
    required this.baiHocId,
    required this.ngay,
    required this.thoiGianGiay,
    required this.xpNhan,
    required this.soCauDung,
    required this.soCauSai,
    required this.hoanHao,
  });

  factory CloudLessonHistoryItem.fromMap(Map<String, dynamic> d) =>
      CloudLessonHistoryItem(
        baiHocId: (d['baiHocId'] as num?)?.toInt() ?? 1,
        ngay: (d['ngay'] as String?) ?? AppState.dayOf(DateTime.now()),
        thoiGianGiay: (d['thoiGianGiay'] as num?)?.toInt() ?? 0,
        xpNhan: (d['xpNhan'] as num?)?.toInt() ?? 0,
        soCauDung: (d['soCauDung'] as num?)?.toInt() ?? 0,
        soCauSai: (d['soCauSai'] as num?)?.toInt() ?? 0,
        hoanHao: (d['hoanHao'] as bool?) ?? false,
      );
}

/// Bản ghi kết quả bài kiểm tra lưu trên Cloud Firestore.
class CloudTestResultItem {
  final String loai;
  final String ngay;
  final int thoiDiem;
  final int soCauDung;
  final int tongSoCau;
  final int phanTram;
  final int thoiGianGiay;
  final Map<String, int> kyNang;

  const CloudTestResultItem({
    required this.loai,
    required this.ngay,
    required this.thoiDiem,
    required this.soCauDung,
    required this.tongSoCau,
    required this.phanTram,
    required this.thoiGianGiay,
    required this.kyNang,
  });

  factory CloudTestResultItem.fromMap(Map<String, dynamic> d) {
    final rawSkills = d['kyNang'];
    final skills = <String, int>{};
    if (rawSkills is Map) {
      for (final e in rawSkills.entries) {
        skills['${e.key}'] = (e.value as num?)?.toInt() ?? 0;
      }
    }
    return CloudTestResultItem(
      loai: (d['loai'] as String?) ?? 'final',
      ngay: (d['ngay'] as String?) ?? AppState.dayOf(DateTime.now()),
      thoiDiem: (d['thoiDiem'] as num?)?.toInt() ?? 0,
      soCauDung: (d['soCauDung'] as num?)?.toInt() ?? 0,
      tongSoCau: (d['tongSoCau'] as num?)?.toInt() ?? 0,
      phanTram: (d['phanTram'] as num?)?.toInt() ?? 0,
      thoiGianGiay: (d['thoiGianGiay'] as num?)?.toInt() ?? 0,
      kyNang: skills,
    );
  }
}

/// Bản ghi lịch sử luyện nói / luyện phát âm lưu trên Cloud Firestore.
class CloudSpeakingHistoryItem {
  final String loai;
  final String cauMau;
  final String cauNhanDien;
  final int diem;
  final bool dat;
  final bool cheDoDemo;
  final int thoiDiem;
  final String ngay;

  const CloudSpeakingHistoryItem({
    required this.loai,
    required this.cauMau,
    required this.cauNhanDien,
    required this.diem,
    required this.dat,
    required this.cheDoDemo,
    required this.thoiDiem,
    required this.ngay,
  });

  factory CloudSpeakingHistoryItem.fromMap(Map<String, dynamic> d) =>
      CloudSpeakingHistoryItem(
        loai: (d['loai'] as String?) ?? 'pronounce',
        cauMau: (d['cauMau'] as String?) ?? '',
        cauNhanDien: (d['cauNhanDien'] as String?) ?? '',
        diem: (d['diem'] as num?)?.toInt() ?? 0,
        dat: (d['dat'] as bool?) ?? false,
        cheDoDemo: (d['cheDoDemo'] as bool?) ?? false,
        thoiDiem: (d['thoiDiem'] as num?)?.toInt() ?? 0,
        ngay: (d['ngay'] as String?) ?? AppState.dayOf(DateTime.now()),
      );
}

/// Gói dữ liệu đầy đủ của một tài khoản tải về từ Cloud Firestore để khôi phục đa thiết bị.
class CloudAccountSnapshot {
  final AppState state;
  final String email;
  final String uid;
  final List<CloudLessonHistoryItem> lessonHistory;
  final List<CloudTestResultItem> testResults;
  final List<CloudSpeakingHistoryItem> speakingHistory;

  const CloudAccountSnapshot({
    required this.state,
    required this.email,
    required this.uid,
    this.lessonHistory = const [],
    this.testResults = const [],
    this.speakingHistory = const [],
  });
}

/// Kết quả đăng ký tài khoản đám mây (Firebase Auth).
enum CloudRegisterStatus { created, emailInUse, weakPassword, invalidEmail, offline }

/// Dịch vụ Firebase tập trung (Firebase Auth + Cloud Firestore) theo kiến trúc
/// Offline-First: SQLite cục bộ luôn là nguồn dữ liệu ưu tiên để app chạy mượt
/// không gián đoạn; khi kết nối Firebase, toàn bộ tài khoản, tiến độ học tập,
/// sổ từ vựng Flashcard, lịch sử AI Chat và bảng xếp hạng được đồng bộ lên Cloud.
class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  static const _kSavedConfigKey = 'firebase_runtime_config_v1';
  static const _kLastSyncKey = 'firebase_last_sync_ms_v1';
  static const _kBackupSnapshotKey = 'firebase_local_backup_v1';
  static const _kCachedEmailKey = 'firebase_last_email_v1';

  final ValueNotifier<FirebaseSyncStatus> status =
      ValueNotifier<FirebaseSyncStatus>(const FirebaseSyncStatus());

  FirebaseApp? _app;
  Timer? _debounceSync;
  String _activeEmail = '';
  bool _initialized = false;

  static const _kPendingLinkKey = 'cloud_link_pending_v1';

  /// uid của Firebase Auth là id document duy nhất trên cloud.
  /// null = chưa đăng nhập cloud -> chỉ lưu local, không đẩy dữ liệu lên.
  String? get _uid {
    final uid = _auth?.currentUser?.uid;
    return (uid == null || uid.isEmpty) ? null : uid;
  }
  
  /// Thông báo lỗi đăng nhập bằng tiếng Việt. `invalid-credential` / `user-not-found` /
  /// `wrong-password` đều là "sai thông tin" (Firebase gộp chung để chống dò email).
  static String authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Địa chỉ email không hợp lệ.';
      case 'user-disabled':
        return 'Tài khoản này đã bị tạm khóa.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Sai email hoặc mật khẩu.';
      case 'too-many-requests':
        return 'Bạn thử quá nhiều lần. Vui lòng đợi ít phút rồi thử lại.';
      case 'network-request-failed':
        return 'Không có kết nối mạng. Vui lòng kiểm tra Internet rồi thử lại.';
      default:
        return 'Không thể đăng nhập (${e.code}). Vui lòng thử lại.';
    }
  }

  FirebaseAuth? get _auth =>
      _app == null ? null : FirebaseAuth.instanceFor(app: _app!);

  FirebaseFirestore? get _firestore =>
      _app == null ? null : FirebaseFirestore.instanceFor(app: _app!);

  bool get isReady => _app != null;

  /// Truy cập công khai cho các service con (AccountService, HistorySyncService, ...).
  FirebaseAuth? get auth => _auth;
  FirebaseFirestore? get firestore => _firestore;

  /// uid Firebase Auth hiện tại; null nếu chưa đăng nhập đám mây.
  String? get currentUid => _uid;

  /// Khởi tạo Firebase an toàn lúc mở app.
  /// Không bao giờ throw lỗi làm crash ứng dụng khi chưa dán config hoặc mất mạng.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      _activeEmail = prefs.getString(_kCachedEmailKey) ?? '';
      final lastMs = prefs.getInt(_kLastSyncKey);
      final lastSync =
          lastMs != null ? DateTime.fromMillisecondsSinceEpoch(lastMs) : null;

      // Ưu tiên config đã cấu hình trong Settings; nếu không có thì dùng DefaultFirebaseOptions
      FirebaseOptions? opts;
      final savedJson = prefs.getString(_kSavedConfigKey);
      if (savedJson != null && savedJson.isNotEmpty) {
        try {
          final decoded = jsonDecode(savedJson);
          if (decoded is Map<String, dynamic>) {
            opts = DefaultFirebaseOptions.fromMap(decoded);
          }
        } catch (e, st) {
          logError('firebase_service.init', e, st);
        }
      }
      // Cấu hình đã lưu từ project Firebase cũ (trước khi nhóm chuyển sang project mới) -> bỏ đi
      // để không vô tình kết nối nhầm project cũ trên máy đã từng cài bản trước.
      if (opts != null && opts.projectId == 'english-app-nhom9') {
        opts = null;
        await prefs.remove(_kSavedConfigKey);
      }
      if (!DefaultFirebaseOptions.isValidOptions(opts) &&
          DefaultFirebaseOptions.isConfigured) {
        opts = DefaultFirebaseOptions.currentPlatform;
      }

      if (!DefaultFirebaseOptions.isValidOptions(opts)) {
        // Thử xem Android native google-services.json có sẵn hay không
        if (!kIsWeb) {
          try {
            final app = Firebase.apps.isNotEmpty
                ? Firebase.apps.first
                : await Firebase.initializeApp();
            _attachApp(app, lastSync: lastSync);
            return;
          } catch (_) {
            // Chưa có google-services.json: giữ chế độ Offline-First an toàn
          }
        }
        status.value = FirebaseSyncStatus(
          state: FirebaseConnectionState.notConfigured,
          lastSyncedAt: lastSync,
          message:
              'Offline-First SQLite active · Paste Firebase config to enable Cloud Sync',
        );
        return;
      }

      await _initializeWithOptions(opts!, lastSync: lastSync);
    } catch (e, st) {
      logError('FirebaseService.init', e, st);
      status.value = const FirebaseSyncStatus(
        state: FirebaseConnectionState.notConfigured,
        message: 'Offline-First mode active · Configure Firebase anytime',
      );
    }
  }

  /// Ghi nhận bài học một lần cho mỗi tài khoản (Firestore rules kiểm soát).
  Future<void> claimLesson(int id) async {
    final uid = _uid, db = _firestore;
    if (uid == null || db == null) return;
    try {
      final batch = db.batch()
        ..set(db.doc('xp_claims/$uid/lessons/$id'),
            {'at': FieldValue.serverTimestamp()})
        ..set(db.doc('verified_scores/$uid'),
            {'score': FieldValue.increment(10), 'last': '$id'},
            SetOptions(merge: true));
      await batch.commit();
    } catch (e, st) {
      logError('FirebaseService.claimLesson', e, st);
    }
  }

  Future<void> _pullAndMerge(
    DocumentReference<Map<String, dynamic>> userRef, AppState s) async {
  const server = GetOptions(source: Source.server);
  const wait = Duration(seconds: 8);
  final data = (await userRef.get(server).timeout(wait)).data();
  if (data == null) return; // cloud chưa có dữ liệu
  final cards =
      await userRef.collection('vocab_cards').get(server).timeout(wait);
  int so(String k) => (data[k] as num?)?.toInt() ?? 0;

  final cloud = AppState.newUser(userId: s.userId, name: s.name)
    ..prefs = data['prefs'] is Map<String, dynamic>
        ? Prefs.fromJson(data['prefs'] as Map<String, dynamic>)
        : s.prefs
    ..xp = so('xp')
    ..lessonsDone = so('lessonsDone')
    ..perfectLessons = so('perfectLessons')
    ..streak = so('streak')
    ..lastStudy = (data['lastStudy'] as String?) ?? ''
    ..cards = [for (final d in cards.docs) VocabCard.fromJson(d.data())];
  final prog = readCloudProgress(data, cloud.prefs.goal, 0);
  cloud.done = prog.done;
  cloud.doneByGoal.addAll(prog.byGoal);
  mergeProgress(s, cloud);
}

  Future<void> _initializeWithOptions(
    FirebaseOptions opts, {
    DateTime? lastSync,
  }) async {
    status.value = status.value.copyWith(
      state: FirebaseConnectionState.connecting,
      projectId: opts.projectId,
      message: 'Connecting to ${opts.projectId}...',
    );

    // Android: plugin google-services khiến app mặc định đã có sẵn ở tầng native. Nạp nó
    // trước, nếu không thì cấu hình project khác (trong Settings) sẽ báo `duplicate-app`.
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        Firebase.apps.isEmpty) {
      try {
        await Firebase.initializeApp();
      } catch (e, st) {
        logError('FirebaseService.defaultApp', e, st);
      }
    }

    FirebaseApp app;
    final existing = Firebase.apps.where(
      (a) =>
          a.options.projectId == opts.projectId &&
          a.options.apiKey == opts.apiKey,
    );
    if (existing.isNotEmpty) {
      app = existing.first;
    } else if (Firebase.apps.isEmpty) {
      app = await Firebase.initializeApp(options: opts);
    } else {
      // Tên cố định để phiên đăng nhập còn giữ được sau khi mở lại app
      final appName = 'cloud_${opts.appId.replaceAll(':', '_')}';
      app = await Firebase.initializeApp(name: appName, options: opts);
    }
    _attachApp(app, lastSync: lastSync);
  }

  void _attachApp(FirebaseApp app, {DateTime? lastSync}) {
    _app = app;
    final user = _auth?.currentUser;
    status.value = FirebaseSyncStatus(
      state: FirebaseConnectionState.connected,
      projectId: app.options.projectId,
      cloudEmail: user?.email ?? _activeEmail,
      cloudUid: user?.uid ?? '',
      lastSyncedAt: lastSync ?? status.value.lastSyncedAt,
      message: user != null
          ? 'Connected to Cloud Firestore (${app.options.projectId})'
          : 'Firebase ready (${app.options.projectId}) · Sign in or Sync to back up',
    );
  }

  /// Lưu cấu hình Firebase từ người dùng và kết nối trực tiếp ngay không cần build lại.
  Future<FirebaseSyncResult> configureAndConnect(
    FirebaseOptions opts, {
    AppState? currentState,
  }) async {
    if (!DefaultFirebaseOptions.isValidOptions(opts)) {
      return const FirebaseSyncResult(
        false,
        'Invalid Firebase config. Please check apiKey, appId, messagingSenderId, projectId.',
      );
    }
    try {
      await _initializeWithOptions(opts);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kSavedConfigKey,
        jsonEncode(DefaultFirebaseOptions.toMap(opts)),
      );

      // Thử đồng bộ luôn nếu đang có tài khoản đăng nhập
      if (currentState != null && currentState.loggedIn) {
        final res = await syncStateUp(currentState, manual: true);
        if (res.ok) {
          return FirebaseSyncResult(
            true,
            'Connected to "${opts.projectId}" & synced progress to Cloud Firestore!',
          );
        }
        return FirebaseSyncResult(
          true,
          'Connected to "${opts.projectId}". (${res.message})',
        );
      }
      return FirebaseSyncResult(
        true,
        'Connected to Firebase project "${opts.projectId}" successfully!',
      );
    } catch (e) {
      status.value = status.value.copyWith(
        state: FirebaseConnectionState.error,
        message: 'Connection error: $e',
      );
      return FirebaseSyncResult(false, 'Could not connect to Firebase: $e');
    }
  }

  /// Ngắt cấu hình runtime (quay về Offline-First SQLite thuần).
  Future<void> disconnectConfig() async {
    try {
      await _auth?.signOut();
    } catch (e, st) {
      logError('firebase_service.disconnectConfig', e, st);
    }
    _app = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSavedConfigKey);
    status.value = const FirebaseSyncStatus(
      state: FirebaseConnectionState.notConfigured,
      message: 'Disconnected · Running in Offline-First SQLite mode',
    );
  }

  // ------------------------------------------------------- Firebase Auth Sync

  /// ĐĂNG KÝ: chỉ gọi createUser (không tự đăng nhập hộ như trước).
  /// Trả về trạng thái rõ ràng để giao diện báo đúng lỗi cho người dùng.
  Future<CloudRegisterStatus> registerCloud({
    required String name,
    required String email,
    required String password,
  }) async {
    final mail = normalizeEmail(email);
    if (!isReady) await init();
    if (!isReady) return CloudRegisterStatus.offline;
    try {
      final cred = await _auth!
          .createUserWithEmailAndPassword(email: mail, password: password)
          .timeout(const Duration(seconds: 10));
      await cred.user?.updateDisplayName(name);
      _activeEmail = mail;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCachedEmailKey, mail);
      status.value = status.value.copyWith(
        state: FirebaseConnectionState.connected,
        cloudEmail: cred.user?.email ?? mail,
        cloudUid: cred.user?.uid ?? '',
      );
      return CloudRegisterStatus.created;
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseService.registerCloud (${e.code}): ${e.message}');
      switch (e.code) {
        case 'email-already-in-use':
          return CloudRegisterStatus.emailInUse;
        case 'weak-password':
          return CloudRegisterStatus.weakPassword;
        case 'invalid-email':
          return CloudRegisterStatus.invalidEmail;
        default:
          return CloudRegisterStatus.offline; // mất mạng, v.v.
      }
    } on TimeoutException {
      return CloudRegisterStatus.offline;
    } catch (e, st) {
      logError('FirebaseService.registerCloud', e, st);
      return CloudRegisterStatus.offline;
    }
  }

  /// Tài khoản tạo lúc offline: đánh dấu rõ ràng để liên kết lên cloud ở lần đăng nhập sau
  /// (thay cho việc đoán "chưa có tài khoản" từ lỗi invalid-credential).
  Future<void> markPendingCloudLink(String email) async {
    final p = await SharedPreferences.getInstance();
    final set = (p.getStringList(_kPendingLinkKey) ?? <String>[]).toSet()
      ..add(normalizeEmail(email));
    await p.setStringList(_kPendingLinkKey, set.toList());
  }

  Future<bool> _hasPendingLink(String mail) async =>
      (await SharedPreferences.getInstance())
          .getStringList(_kPendingLinkKey)
          ?.contains(mail) ??
      false;

  Future<void> _clearPendingLink(String mail) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
      _kPendingLinkKey,
      (p.getStringList(_kPendingLinkKey) ?? <String>[])
          .where((e) => e != mail)
          .toList(),
    );
  }

  /// ĐĂNG NHẬP: chỉ gọi signIn. Không tự tạo tài khoản khi đăng nhập sai.
  /// Hợp nhất tiến độ từ Cloud Firestore (nếu có) vào dữ liệu cục bộ.
  Future<AppState?> syncLogin({
    required String email,
    required String password,
    required AppState localState,
  }) async {
    final mail = normalizeEmail(email);
    _activeEmail = mail;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCachedEmailKey, mail);

    if (!isReady) return null;

    var linked = false;
    if (await _hasPendingLink(mail)) {
      // tài khoản tạo lúc offline -> liên kết lên Firebase Auth một cách tường minh
      linked = await registerCloud(
            name: localState.name,
            email: mail,
            password: password,
          ) ==
          CloudRegisterStatus.created;
    }
    if (!linked) {
      try {
        final cred = await _auth!
            .signInWithEmailAndPassword(email: mail, password: password)
            .timeout(const Duration(seconds: 8));
        status.value = status.value.copyWith(
          state: FirebaseConnectionState.connected,
          cloudEmail: cred.user?.email ?? mail,
          cloudUid: cred.user?.uid ?? '',
        );
      } on FirebaseAuthException catch (e) {
        // KHÔNG tạo tài khoản ở đây: chỉ báo trạng thái, dữ liệu vẫn nằm trên máy.
        debugPrint('FirebaseService.syncLogin (${e.code})');
        status.value = status.value.copyWith(
          state: FirebaseConnectionState.error,
          message: authErrorMessage(e),
        );
        return null;
      } on TimeoutException {
        status.value = status.value.copyWith(
          state: FirebaseConnectionState.error,
          message: 'Kết nối quá lâu, dữ liệu chỉ lưu trên máy.',
        );
        return null;
      } catch (e, st) {
        logError('FirebaseService.syncLogin.signIn', e, st);
        return null;
      }
    }
    if (_uid != null) await _clearPendingLink(mail);

    try {
      final cloud = await restoreFromCloud(localState);
      final merged =
          cloud == null ? localState : mergeProgress(localState, cloud);
      await syncStateUp(merged, email: mail);
      return cloud == null ? null : merged;
    } catch (e, st) {
      logError('FirebaseService.syncLogin.merge', e, st);
      return null;
    }
  }

  /// Đăng xuất khỏi Firebase Auth.
  Future<void> syncSignOut() async {
    if (!isReady) return;
    LeaderboardService.instance.cancelRetry();
    try {
      await _auth?.signOut();
      status.value = status.value.copyWith(
        cloudUid: '',
        message: 'Signed out of Firebase Cloud',
      );
    } catch (e, st) {
      logError('firebase_service.syncSignOut', e, st);
    }
  }

  // ----------------------------------------------------- Cloud Firestore Sync

  /// Lên lịch đồng bộ nền (debounce 1.2s) mỗi khi [Storage.save] lưu tiến độ SQLite.
  void scheduleAutoSync(AppState s, {int attempt = 0}) {
    if (!s.loggedIn || s.userId == 0) return;
    _debounceSync?.cancel();
    final delay = attempt == 0
        ? const Duration(milliseconds: 1200)
        : Duration(seconds: 15 * attempt); // thử lại sau 15s, 30s, 45s
    _debounceSync = Timer(delay, () async {
      final r = await syncStateUp(s, manual: false);
      if (!r.ok && _uid != null && attempt < 3) {
        status.value = status.value.copyWith(
          message: 'Đồng bộ thất bại, sẽ thử lại sau ${15 * (attempt + 1)} giây.',
        );
        scheduleAutoSync(s, attempt: attempt + 1);
      }
    });
  }

  /// Chuyển đổi [AppState] thành payload chuẩn Cloud Firestore.
  static Map<String, dynamic> buildUserDocument(
    AppState s, {
    String email = '',
  }) =>
      {
        'userId': s.userId,
        'name': s.name,
        if (email.isNotEmpty) 'email': email,
        'prefs': s.prefs.toJson(),
        'xp': s.xp,
        'hearts': s.hearts,
        'thoiGianHoiTim': s.thoiGianHoiTim,
        'streak': s.streak,
        'done': s.done,
        'doneByGoal': {...s.doneByGoal, s.prefs.goal: s.done},
        'lastStudy': s.lastStudy,
        'dayKey': s.dayKey,
        'dLessons': s.dLessons,
        'dXp': s.dXp,
        'dReviews': s.dReviews,
        'lessonsDone': s.lessonsDone,
        'perfectLessons': s.perfectLessons,
        'reminderOn': s.reminderOn,
        'reminderHour': s.reminderHour,
        'reminderMinute': s.reminderMinute,
        'vocabCount': s.cards.length,
        'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      };

  /// Đẩy toàn bộ hồ sơ học tập, sổ từ vựng Flashcard và xếp hạng lên Cloud Firestore.
  Future<FirebaseSyncResult> syncStateUp(
    AppState s, {
    String? email,
    bool manual = false,
  }) async {
    await _saveLocalCloudSnapshot(s);

    final docId = _uid;
    if (!isReady || docId == null) {
      // Chưa đăng nhập Firebase -> chỉ lưu local, không đẩy lên cloud
      final msg = (isReady && docId == null)
          ? 'Chưa đăng nhập đám mây: dữ liệu đang lưu trên máy.'
          : 'Đã lưu bản sao trên máy. Kết nối Firebase để đồng bộ.';
      status.value = status.value.copyWith(
        lastSyncedAt: DateTime.now(),
        syncedCardsCount: s.cards.length,
        message: msg,
      );
      return FirebaseSyncResult(false, msg);
    }
    final localMail = await DatabaseHelper.instance.emailOf(s.userId);
if (localMail != normalizeEmail(_auth?.currentUser?.email ?? '')) {
  return const FirebaseSyncResult(
      false, 'Tài khoản đám mây không khớp tài khoản trên máy.');
}
    final db = _firestore!;
    final userMail = email ?? _auth?.currentUser?.email ?? _activeEmail;

    status.value = status.value.copyWith(
      state: FirebaseConnectionState.syncing,
      message: 'Đang đồng bộ hồ sơ và ${s.cards.length} thẻ từ vựng...',
    );

    try {
      final userRef = db.collection('users').doc(docId);
      await _pullAndMerge(userRef, s);
await DatabaseHelper.instance.saveState(s);
      final payload = buildUserDocument(s, email: userMail);
      payload['updatedAt'] = FieldValue.serverTimestamp();

      // 1. Lưu hồ sơ chính vào `users/{uid}`
      await userRef
          .set(payload, SetOptions(merge: true))
          .timeout(const Duration(seconds: 8));

      // 2. Đồng bộ sổ từ vựng Flashcard vào `users/{uid}/vocab_cards`
      final batch = db.batch();
      final vocabCol = userRef.collection('vocab_cards');
      for (final card in s.cards) {
        batch.set(vocabCol.doc('${card.id}'), card.toJson(), SetOptions(merge: true));
      }

      await batch.commit().timeout(const Duration(seconds: 8));

      // Gửi lại lịch sử học đã xếp hàng đợi lúc mất mạng
      unawaited(HistorySyncService.instance.flushOutbox(s.userId));

      // 3. Cập nhật bảng xếp hạng `leaderboard/{uid}` bằng một lệnh ghi riêng: nếu Firestore Rules
      // từ chối thì hồ sơ và sổ từ vựng ở trên vẫn đã đồng bộ xong.
      try {
        await LeaderboardService.instance.publish(s);
      } catch (e, st) {
        logError('FirebaseService.syncStateUp.leaderboard', e, st);
      }

      final now = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLastSyncKey, now.millisecondsSinceEpoch);

      status.value = status.value.copyWith(
        state: FirebaseConnectionState.connected,
        cloudEmail: userMail,
        cloudUid: docId,
        lastSyncedAt: now,
        syncedCardsCount: s.cards.length,
        message: 'Đã đồng bộ (${s.xp} XP · ${s.cards.length} thẻ từ vựng)',
      );
      return FirebaseSyncResult(
        true,
        'Đã đồng bộ ${s.xp} XP và ${s.cards.length} thẻ từ vựng lên Cloud Firestore.',
      );
    } catch (e, st) {
      logError('FirebaseService.syncStateUp', e, st);
      status.value = status.value.copyWith(
        state: FirebaseConnectionState.error,
        message: 'Đồng bộ thất bại (mất mạng hoặc bị Firestore Rules từ chối).',
      );
      return FirebaseSyncResult(
        false,
        'Đồng bộ thất bại: $e. Kiểm tra mạng và Firestore Rules.',
      );
    }
  }

  Future<void> deleteCloudCard(int id) async {
  final uid = _uid;
  if (uid == null) return;
  try {
    await _firestore!.collection('users').doc(uid)
        .collection('vocab_cards').doc('$id').delete();
  } catch (e, st) {
    logError('FirebaseService.deleteCloudCard', e, st);
  }
}

  /// Tải tiến độ học và sổ từ vựng từ Cloud Firestore về thiết bị.
  Future<AppState?> restoreFromCloud(AppState current) async {
    final docId = _uid;
    if (!isReady || docId == null) return null;
    final db = _firestore!;

    status.value = status.value.copyWith(
      state: FirebaseConnectionState.syncing,
      message: 'Đang khôi phục tiến độ từ Cloud Firestore...',
    );

    try {
      final snap = await db.collection('users').doc(docId).get();
      if (!snap.exists || snap.data() == null) {
        status.value = status.value.copyWith(
          state: FirebaseConnectionState.connected,
          message: 'Chưa có bản sao trên đám mây · bấm Đồng bộ để tạo.',
        );
        return null;
      }

      final data = snap.data()!;
      final cardsSnap =
          await db.collection('users').doc(docId).collection('vocab_cards').get();
      final cloudCards = <VocabCard>[];
      for (final d in cardsSnap.docs) {
        try {
          cloudCards.add(VocabCard.fromJson(d.data()));
        } catch (e, st) {
          logError('firebase_service.restoreFromCloud', e, st);
        }
      }

      final restoredPrefs = data['prefs'] is Map<String, dynamic>
          ? Prefs.fromJson(data['prefs'] as Map<String, dynamic>)
          : current.prefs;
      final prog = readCloudProgress(data, restoredPrefs.goal, current.done);
      final restored = AppState(
        userId: current.userId,
        name: (data['name'] as String?) ?? current.name,
        prefs: restoredPrefs,
        doneByGoal: prog.byGoal,
        xp: (data['xp'] as num?)?.toInt() ?? current.xp,
        hearts: (data['hearts'] as num?)?.toInt() ?? current.hearts,
        thoiGianHoiTim:
            (data['thoiGianHoiTim'] as num?)?.toInt() ?? current.thoiGianHoiTim,
        streak: (data['streak'] as num?)?.toInt() ?? current.streak,
        done: prog.done,
        lastStudy: (data['lastStudy'] as String?) ?? current.lastStudy,
        loggedIn: true,
        cards: cloudCards.isNotEmpty ? cloudCards : current.cards,
        dayKey: (data['dayKey'] as String?) ?? current.dayKey,
        dLessons: (data['dLessons'] as num?)?.toInt() ?? current.dLessons,
        dXp: (data['dXp'] as num?)?.toInt() ?? current.dXp,
        dReviews: (data['dReviews'] as num?)?.toInt() ?? current.dReviews,
        lessonsDone:
            (data['lessonsDone'] as num?)?.toInt() ?? current.lessonsDone,
        perfectLessons:
            (data['perfectLessons'] as num?)?.toInt() ?? current.perfectLessons,
        reminderOn: (data['reminderOn'] as bool?) ?? current.reminderOn,
        reminderHour:
            (data['reminderHour'] as num?)?.toInt() ?? current.reminderHour,
        reminderMinute:
            (data['reminderMinute'] as num?)?.toInt() ?? current.reminderMinute,
      );

      final now = DateTime.now();
      status.value = status.value.copyWith(
        state: FirebaseConnectionState.connected,
        lastSyncedAt: now,
        syncedCardsCount: restored.cards.length,
        message: 'Đã khôi phục ${restored.xp} XP và ${restored.cards.length} thẻ từ vựng từ đám mây.',
      );
      return restored;
    } catch (e, st) {
      logError('FirebaseService.restoreFromCloud', e, st);
      status.value = status.value.copyWith(
        state: FirebaseConnectionState.error,
        message: 'Khôi phục thất bại: $e',
      );
      return null;
    }
  }

  /// Ghi lịch sử hoàn thành bài học (`users/{uid}/lesson_history`). Xem [HistorySyncService].
  Future<void> syncLessonHistory({
    required int userId,
    required int baiHocId,
    required int seconds,
    required int xp,
    required int right,
    required int wrong,
    required bool perfect,
  }) =>
      HistorySyncService.instance.lessonHistory(
        userId: userId,
        baiHocId: baiHocId,
        seconds: seconds,
        xp: xp,
        right: right,
        wrong: wrong,
        perfect: perfect,
      );

  /// Ghi kết quả bài kiểm tra cuối khóa (`users/{uid}/test_results`).
  Future<void> syncTestResult({
    required int userId,
    required String kind,
    required int right,
    required int total,
    required int seconds,
    required Map<String, int> skills,
  }) =>
      HistorySyncService.instance.testResult(
        userId: userId,
        kind: kind,
        right: right,
        total: total,
        seconds: seconds,
        skills: skills,
      );

  /// Ghi lịch sử luyện phát âm / luyện nói (`users/{uid}/speaking_history`).
  Future<void> syncSpeakingHistory({
    required int userId,
    required String kind,
    required String target,
    required String heard,
    required int score,
    required bool passed,
    required bool demo,
  }) =>
      HistorySyncService.instance.speakingHistory(
        userId: userId,
        kind: kind,
        target: target,
        heard: heard,
        score: score,
        passed: passed,
        demo: demo,
      );

  /// Tải toàn bộ gói dữ liệu tài khoản (hồ sơ + từ vựng + lịch sử học/kiểm tra/luyện nói) từ Firestore.
  Future<CloudAccountSnapshot?> fetchCloudSnapshot(
    AppState baseState, {
    String? email,
    String? uidOverride,
  }) async {
    if (!isReady) return null;
    final db = _firestore!;
    final uid = uidOverride ?? _uid;
    if (uid == null) return null;
    final mail = email ?? _auth?.currentUser?.email ?? _activeEmail;

    try {
      final userRef = db.collection('users').doc(uid);
      final snap = await userRef.get().timeout(const Duration(seconds: 10));
      if (!snap.exists || snap.data() == null) return null;
      final data = snap.data()!;

      final cardsSnap = await userRef
          .collection('vocab_cards')
          .get()
          .timeout(const Duration(seconds: 10));
      final cloudCards = <VocabCard>[];
      for (final d in cardsSnap.docs) {
        try {
          cloudCards.add(VocabCard.fromJson(d.data()));
        } catch (e, st) {
          logError('firebase_service.fetchCloudSnapshot', e, st);
        }
      }

      final lessonHist = <CloudLessonHistoryItem>[];
      try {
        final lhSnap = await userRef
            .collection('lesson_history')
            .get()
            .timeout(const Duration(seconds: 10));
        for (final d in lhSnap.docs) {
          lessonHist.add(CloudLessonHistoryItem.fromMap(d.data()));
        }
      } catch (e, st) {
        logError('firebase_service.fetchCloudSnapshot', e, st);
      }

      final testHist = <CloudTestResultItem>[];
      try {
        final trSnap = await userRef
            .collection('test_results')
            .get()
            .timeout(const Duration(seconds: 10));
        for (final d in trSnap.docs) {
          testHist.add(CloudTestResultItem.fromMap(d.data()));
        }
      } catch (e, st) {
        logError('firebase_service.fetchCloudSnapshot', e, st);
      }

      final speakingHist = <CloudSpeakingHistoryItem>[];
      try {
        final spSnap = await userRef
            .collection('speaking_history')
            .get()
            .timeout(const Duration(seconds: 10));
        for (final d in spSnap.docs) {
          speakingHist.add(CloudSpeakingHistoryItem.fromMap(d.data()));
        }
      } catch (e, st) {
        logError('firebase_service.fetchCloudSnapshot', e, st);
      }

      final restoredPrefs = data['prefs'] is Map<String, dynamic>
          ? Prefs.fromJson(data['prefs'] as Map<String, dynamic>)
          : baseState.prefs;
      final prog = readCloudProgress(data, restoredPrefs.goal, baseState.done);
      final restored = AppState(
        userId: baseState.userId,
        name: (data['name'] as String?) ?? baseState.name,
        prefs: restoredPrefs,
        doneByGoal: prog.byGoal,
        xp: (data['xp'] as num?)?.toInt() ?? baseState.xp,
        hearts: (data['hearts'] as num?)?.toInt() ?? baseState.hearts,
        thoiGianHoiTim: (data['thoiGianHoiTim'] as num?)?.toInt() ??
            baseState.thoiGianHoiTim,
        streak: (data['streak'] as num?)?.toInt() ?? baseState.streak,
        done: prog.done,
        lastStudy: (data['lastStudy'] as String?) ?? baseState.lastStudy,
        loggedIn: true,
        cards: cloudCards.isNotEmpty ? cloudCards : baseState.cards,
        dayKey: (data['dayKey'] as String?) ?? baseState.dayKey,
        dLessons: (data['dLessons'] as num?)?.toInt() ?? baseState.dLessons,
        dXp: (data['dXp'] as num?)?.toInt() ?? baseState.dXp,
        dReviews: (data['dReviews'] as num?)?.toInt() ?? baseState.dReviews,
        lessonsDone:
            (data['lessonsDone'] as num?)?.toInt() ?? baseState.lessonsDone,
        perfectLessons: (data['perfectLessons'] as num?)?.toInt() ??
            baseState.perfectLessons,
        reminderOn: (data['reminderOn'] as bool?) ?? baseState.reminderOn,
        reminderHour:
            (data['reminderHour'] as num?)?.toInt() ?? baseState.reminderHour,
        reminderMinute: (data['reminderMinute'] as num?)?.toInt() ??
            baseState.reminderMinute,
      );

      return CloudAccountSnapshot(
        state: restored,
        email: mail,
        uid: uid,
        lessonHistory: lessonHist,
        testResults: testHist,
        speakingHistory: speakingHist,
      );
    } catch (e, st) {
      logError('FirebaseService.fetchCloudSnapshot', e, st);
      return null;
    }
  }

  /// Đăng nhập đa thiết bị thông qua Firebase Auth khi SQLite cục bộ chưa có tài khoản.
  /// Chỉ dùng Firebase Auth (không còn đối chiếu mã băm lưu trên Firestore).
  /// Trả về [CloudAccountSnapshot] gồm tiến độ, từ vựng và lịch sử học từ Cloud Firestore.
  /// Ném [CloudLoginException] với thông báo tiếng Việt nếu sai thông tin hoặc mất mạng.
  Future<CloudAccountSnapshot> loginFromCloud(
    String email,
    String password,
  ) async {
    final mail = normalizeEmail(email);
    if (!isReady) await init();
    if (!isReady) {
      throw const CloudLoginException(
        'Không kết nối được máy chủ. Hãy kiểm tra mạng rồi thử lại.',
      );
    }
    try {
      final cred = await _auth!
          .signInWithEmailAndPassword(email: mail, password: password)
          .timeout(const Duration(seconds: 10));
      final user = cred.user;
      if (user == null) {
        throw const CloudLoginException('Sai email hoặc mật khẩu.');
      }
      _activeEmail = mail;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCachedEmailKey, mail);
      status.value = status.value.copyWith(
        state: FirebaseConnectionState.connected,
        cloudEmail: user.email ?? mail,
        cloudUid: user.uid,
      );
      final fallbackName = (user.displayName != null &&
              user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : mail.split('@').first;
      final base = AppState.newUser(userId: 0, name: fallbackName)
        ..loggedIn = true;
      final snap = await fetchCloudSnapshot(
        base,
        email: mail,
        uidOverride: user.uid,
      );
      return snap ?? CloudAccountSnapshot(state: base, email: mail, uid: user.uid);
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseService.loginFromCloud (${e.code})');
      throw CloudLoginException(authErrorMessage(e));
    } on TimeoutException {
      throw const CloudLoginException(
        'Kết nối máy chủ quá lâu. Vui lòng kiểm tra mạng và thử lại.',
      );
    }
  }

  /// Ghi nhật ký hội thoại AI (`users/{uid}/ai_conversations`), chỉ khi người dùng cho phép.
  Future<void> syncAiConversationTurn({
    required int userId,
    required String scenarioId,
    required String userText,
    required String aiReply,
    required String correction,
    required int score,
    required String provider,
  }) =>
      HistorySyncService.instance.aiConversationTurn(
        userId: userId,
        scenarioId: scenarioId,
        userText: userText,
        aiReply: aiReply,
        correction: correction,
        score: score,
        provider: provider,
      );

  /// Lấy bảng xếp hạng học viên. Xem [LeaderboardService].
  Future<List<LeaderboardEntry>> fetchLeaderboard(AppState currentUser) =>
      LeaderboardService.instance.fetch(currentUser);

  Future<void> _saveLocalCloudSnapshot(AppState s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kBackupSnapshotKey, jsonEncode(s.toJson()));
    } catch (e, st) {
      logError('firebase_service._saveLocalCloudSnapshot', e, st);
    }
  }
}
