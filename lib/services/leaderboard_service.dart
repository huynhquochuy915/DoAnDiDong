import 'dart:async';
import 'dart:math' show min;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/logger.dart';
import '../firebase/firebase_service.dart';
import '../models/app_state.dart';

/// Một dòng trên bảng xếp hạng Cloud Firestore (`leaderboard` collection).
class LeaderboardEntry {
  final String uid;
  final String name;
  final int xp;
  final int streak;
  final int done;
  final int level;
  final bool isCurrentUser;

  const LeaderboardEntry({
    required this.uid,
    required this.name,
    required this.xp,
    required this.streak,
    required this.done,
    required this.level,
    this.isCurrentUser = false,
  });
}

/// Đọc và ghi bảng xếp hạng trên Cloud Firestore (tách riêng khỏi FirebaseService).
class LeaderboardService {
  LeaderboardService._();
  static final LeaderboardService instance = LeaderboardService._();

  /// Hai giá trị này phải khớp `match /leaderboard/{uid}` trong firestore.rules.
  static const maxXpStep = 200;
  static const xpCooldown = Duration(seconds: 60);

  Timer? _retry;

  /// XP được phép đưa lên bảng xếp hạng ở lần ghi này. [published] là XP đang có trên
  /// cloud (null = chưa có document). Không bao giờ giảm, mỗi lần tăng tối đa [maxXpStep].
  static int nextXp(int? published, int local) => published == null
      ? min(local, maxXpStep)
      : local.clamp(published, published + maxXpStep);

  /// Ghi điểm của người đang đăng nhập. Nếu XP trên máy còn cao hơn mức vừa ghi (học
  /// offline nhiều, hoặc chưa hết thời gian chờ) thì hẹn giờ ghi tiếp phần còn lại.
  Future<void> publish(AppState s) async {
    final fs = FirebaseService.instance;
    final db = fs.firestore;
    final uid = fs.currentUid;
    if (db == null || uid == null) return;

    const timeout = Duration(seconds: 8);
    final ref = db.collection('leaderboard').doc(uid);
    final snap = await ref
        .get(const GetOptions(source: Source.server))
        .timeout(timeout);
    final old =
        snap.exists ? (snap.data()?['xp'] as num?)?.toInt() ?? 0 : null;
    final xp = nextXp(old, s.xp);
    final increased = old == null || xp > old;

    final info = <String, Object>{
      'uid': uid,
      'name': s.name,
      'streak': s.streak,
      'done': s.done,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    var written = xp;
    try {
      await ref.set({
        ...info,
        if (increased) ...{
          'xp': xp,
          'level': 1 + xp ~/ 150,
          'xpAt': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true)).timeout(timeout);
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied' || old == null || !increased) rethrow;
      // Thường là do chưa đủ 60 giây: vẫn cập nhật tên, chuỗi ngày; XP để lần sau.
      written = old;
      await ref.set(info, SetOptions(merge: true)).timeout(timeout);
    }

    if (written < s.xp) {
      _retry ??= Timer(xpCooldown + const Duration(seconds: 2), () {
        _retry = null;
        if (FirebaseService.instance.currentUid != uid) return;
        publish(s).catchError(
            (Object e, StackTrace st) => logError('LeaderboardService.retry', e, st));
      });
    }
  }

  /// Hủy lần ghi đang hẹn (khi đăng xuất hoặc xóa tài khoản).
  void cancelRetry() {
    _retry?.cancel();
    _retry = null;
  }

  /// Top 20 người có XP cao nhất. Chưa kết nối hoặc lỗi mạng thì chỉ trả về chính người dùng
  /// (không còn hiển thị người dùng giả để tránh gây hiểu nhầm).
  Future<List<LeaderboardEntry>> fetch(AppState currentUser) async {
    final fs = FirebaseService.instance;
    final myDocId = fs.currentUid ?? '';
    final me = LeaderboardEntry(
      uid: myDocId,
      name: currentUser.name,
      xp: currentUser.xp,
      streak: currentUser.streak,
      done: currentUser.done,
      level: 1 + currentUser.xp ~/ 150,
      isCurrentUser: true,
    );

    final db = fs.firestore;
    if (!fs.isReady || db == null || myDocId.isEmpty) return [me];
    try {
      final snap = await db
          .collection('leaderboard')
          .orderBy('xp', descending: true)
          .limit(20)
          .get();
      final list = <LeaderboardEntry>[];
      var containsMe = false;
      for (final doc in snap.docs) {
        final d = doc.data();
        final uid = (d['uid'] as String?) ?? doc.id;
        final isMe = uid == myDocId;
        if (isMe) containsMe = true;
        list.add(LeaderboardEntry(
          uid: uid,
          name: (d['name'] as String?) ?? 'Learner',
          xp: (d['xp'] as num?)?.toInt() ?? 0,
          streak: (d['streak'] as num?)?.toInt() ?? 0,
          done: (d['done'] as num?)?.toInt() ?? 0,
          level: (d['level'] as num?)?.toInt() ?? 1,
          isCurrentUser: isMe,
        ));
      }
      if (!containsMe) {
        list.add(me);
        list.sort((a, b) => b.xp.compareTo(a.xp));
      }
      return list;
    } catch (e, st) {
      logError('LeaderboardService.fetch', e, st);
      return [me];
    }
  }
}
