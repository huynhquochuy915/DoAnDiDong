import 'dart:math';

import 'prefs.dart';
import 'vocab_card.dart';

/// Toàn bộ dữ liệu người dùng, được lưu trong máy (xem core/storage.dart)
class AppState {
  /// Tim tối đa và thời gian hồi 1 tim (yêu cầu: 4 giờ / tim, tối đa 5)
  static const maxHearts = 5;
  static const heartInterval = Duration(hours: 4);

  int userId; // id trong bảng NguoiDung (0 = chưa có tài khoản)
  String name;
  Prefs prefs;
  int xp, hearts, streak, done; // done = số bài đã hoàn thành trên lộ trình của mục tiêu đang chọn

  /// Tiến độ đã lưu của các mục tiêu khác (mục tiêu đang chọn dùng [done]).
  /// Đổi mục tiêu qua `switchGoal` trong data/learning_tracks.dart.
  final Map<String, int> doneByGoal;
  int thoiGianHoiTim; // mốc (ms) bắt đầu đếm 4 giờ hồi 1 tim; 0 khi tim đầy
  String lastStudy; // yyyy-MM-dd, dùng để tính chuỗi ngày học
  bool loggedIn;
  List<VocabCard> cards;

  // Thống kê dùng cho nhiệm vụ hằng ngày và huy hiệu
  String dayKey; // ngày của bộ đếm "hôm nay"
  int dLessons, dXp, dReviews; // bộ đếm trong ngày
  int lessonsDone, perfectLessons; // tổng cộng

  // Nhắc học hằng ngày
  bool reminderOn;
  int reminderHour, reminderMinute;

  AppState({
    this.userId = 0,
    required this.name,
    required this.prefs,
    required this.xp,
    required this.hearts,
    required this.streak,
    required this.done,
    required this.lastStudy,
    required this.loggedIn,
    required this.cards,
    this.thoiGianHoiTim = 0,
    this.dayKey = '',
    this.dLessons = 0,
    this.dXp = 0,
    this.dReviews = 0,
    this.lessonsDone = 0,
    this.perfectLessons = 0,
    this.reminderOn = false,
    this.reminderHour = 19,
    this.reminderMinute = 0,
    Map<String, int>? doneByGoal,
  }) : doneByGoal = doneByGoal ?? <String, int>{};

  /// Số bài đã xong của một mục tiêu bất kỳ
  int progressFor(String goal) =>
      goal == prefs.goal ? done : (doneByGoal[goal] ?? 0);

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Chuỗi yyyy-MM-dd của một ngày (dùng chung cho DB và màn thống kê)
  static String dayOf(DateTime d) => _day(d);

  /// Tài khoản mới đăng ký: bắt đầu từ 0, sổ từ vựng trống (từ chỉ xuất hiện khi
  /// người học lưu từ hoặc làm sai). Từ điển gốc vẫn được nạp riêng ở bảng TuVung.
  factory AppState.newUser({required int userId, required String name}) =>
      AppState(
        userId: userId,
        name: name,
        prefs: const Prefs('Beginner', 'Travel', 10),
        xp: 0,
        hearts: maxHearts,
        streak: 0,
        done: 0,
        lastStudy: '',
        loggedIn: false,
        cards: [],
      );

  /// Trạng thái rỗng khi chưa có ai đăng nhập (không còn dữ liệu giả của bản demo).
  factory AppState.initial() => AppState(
        name: '',
        prefs: const Prefs('Beginner', 'Travel', 10),
        xp: 0,
        hearts: maxHearts,
        streak: 0,
        done: 0,
        lastStudy: '',
        loggedIn: false,
        cards: [],
      );

  /// Hồi tim theo thời gian thật: cứ [heartInterval] hồi 1 tim, tối đa [maxHearts].
  /// Gọi khi mở app / quay lại app / vào học. Trả về true nếu dữ liệu có thay đổi.
  bool regenHearts([DateTime? now]) {
    final t = (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (hearts >= maxHearts) {
      final changed = thoiGianHoiTim != 0 || hearts > maxHearts;
      hearts = maxHearts;
      thoiGianHoiTim = 0;
      return changed;
    }
    if (thoiGianHoiTim == 0 || thoiGianHoiTim > t) {
      // chưa có mốc (dữ liệu cũ) hoặc đồng hồ máy bị chỉnh lùi: bắt đầu đếm từ bây giờ
      thoiGianHoiTim = t;
      return true;
    }
    final gained = (t - thoiGianHoiTim) ~/ heartInterval.inMilliseconds;
    if (gained <= 0) return false;
    hearts = min(maxHearts, hearts + gained);
    thoiGianHoiTim = hearts >= maxHearts
        ? 0
        : thoiGianHoiTim + gained * heartInterval.inMilliseconds;
    return true;
  }

  /// Mất 1 tim khi trả lời sai. Nếu đang đầy tim thì bắt đầu đếm giờ hồi tim.
  void loseHeart() {
    if (hearts <= 0) return;
    if (hearts >= maxHearts) {
      thoiGianHoiTim = DateTime.now().millisecondsSinceEpoch;
    }
    hearts--;
  }

  /// Thời điểm nhận được tim kế tiếp (null nếu đã đầy tim)
  DateTime? get nextHeartAt => hearts >= maxHearts || thoiGianHoiTim == 0
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          thoiGianHoiTim + heartInterval.inMilliseconds);

  // Số liệu "hôm nay": tự về 0 khi sang ngày mới
  bool get _isToday => dayKey == _day(DateTime.now());
  int get lessonsToday => _isToday ? dLessons : 0;
  int get xpToday => _isToday ? dXp : 0;
  int get reviewsToday => _isToday ? dReviews : 0;

  void _rollDay() {
    final t = _day(DateTime.now());
    if (dayKey != t) {
      dayKey = t;
      dLessons = 0;
      dXp = 0;
      dReviews = 0;
    }
  }

  /// Gọi khi hoàn thành một bài học: học liên tiếp thì chuỗi +1, bỏ ngày thì về 1
  void recordStudy() {
    final today = _day(DateTime.now());
    if (lastStudy == today) return;
    final yesterday = _day(DateTime.now().subtract(const Duration(days: 1)));
    streak = lastStudy == yesterday ? streak + 1 : 1;
    lastStudy = today;
  }

  /// Cập nhật XP, chuỗi ngày, nhiệm vụ và huy hiệu sau mỗi bài học
  void recordLesson(int gain, {required bool perfect}) {
    _rollDay();
    xp += gain;
    dXp += gain;
    dLessons++;
    lessonsDone++;
    if (perfect) perfectLessons++;
    recordStudy();
  }

  /// Gọi mỗi lần ôn xong một thẻ từ vựng
  void recordReview() {
    _rollDay();
    dReviews++;
  }

  /// Đưa các từ làm sai vào sổ: từ mới thì thêm vào đầu, từ đã có thì hẹn ôn lại ngay
  void addReviewWords(List<List<String>> words) {
    var n = 0;
    for (final w in words) {
      final i = cards.indexWhere((c) => c.en.toLowerCase() == w[0].toLowerCase());
      if (i >= 0) {
        cards[i].box = 0;
        cards[i].scheduleIn(Duration.zero);
      } else {
        cards.insert(0,
            VocabCard(DateTime.now().microsecondsSinceEpoch + n++, w[0], w[1], w[2], w[3]));
      }
    }
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'thoiGianHoiTim': thoiGianHoiTim,
        'name': name,
        'prefs': prefs.toJson(),
        'xp': xp,
        'hearts': hearts,
        'streak': streak,
        'done': done,
        'doneByGoal': doneByGoal,
        'lastStudy': lastStudy,
        'loggedIn': loggedIn,
        'cards': cards.map((c) => c.toJson()).toList(),
        'dayKey': dayKey,
        'dLessons': dLessons,
        'dXp': dXp,
        'dReviews': dReviews,
        'lessonsDone': lessonsDone,
        'perfectLessons': perfectLessons,
        'reminderOn': reminderOn,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
      };

  factory AppState.fromJson(Map<String, dynamic> j) => AppState(
        userId: (j['userId'] as int?) ?? 0,
        thoiGianHoiTim: (j['thoiGianHoiTim'] as int?) ?? 0,
        name: j['name'] as String,
        prefs: Prefs.fromJson(j['prefs'] as Map<String, dynamic>),
        xp: j['xp'] as int,
        hearts: j['hearts'] as int,
        streak: j['streak'] as int,
        done: j['done'] as int,
        lastStudy: j['lastStudy'] as String,
        loggedIn: j['loggedIn'] as bool,
        cards: (j['cards'] as List)
            .map((c) => VocabCard.fromJson(c as Map<String, dynamic>))
            .toList(),
        // các trường mới: dữ liệu lưu từ bản cũ chưa có thì dùng giá trị mặc định
        dayKey: (j['dayKey'] as String?) ?? '',
        dLessons: (j['dLessons'] as int?) ?? 0,
        dXp: (j['dXp'] as int?) ?? 0,
        dReviews: (j['dReviews'] as int?) ?? 0,
        lessonsDone: (j['lessonsDone'] as int?) ?? 0,
        perfectLessons: (j['perfectLessons'] as int?) ?? 0,
        reminderOn: (j['reminderOn'] as bool?) ?? false,
        reminderHour: (j['reminderHour'] as int?) ?? 19,
        reminderMinute: (j['reminderMinute'] as int?) ?? 0,
        doneByGoal: {
          if (j['doneByGoal'] is Map)
            for (final e in (j['doneByGoal'] as Map).entries)
              if (e.value is num) e.key.toString(): (e.value as num).toInt(),
        },
      );
}
