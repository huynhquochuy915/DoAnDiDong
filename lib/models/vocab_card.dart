/// Một từ trong sổ từ vựng (flashcard) với lịch ôn theo thời gian thật
class VocabCard {
  final int id;
  final String en, vi, ipa, example;
  bool _saved;
  int _box; // 0..3: độ nhớ, hiển thị bằng 4 vạch
  int _dueAtMs; // thời điểm cần ôn lại (mili giây từ 1970)

  /// Lần sửa cuối của chính thẻ này (mili giây từ 1970). Tự cập nhật mỗi khi đổi
  /// `saved`, `box` hoặc lịch ôn; dùng để chọn bản mới hơn khi đồng bộ nhiều thiết bị.
  int updatedAtMs;

  VocabCard(this.id, this.en, this.vi, this.ipa, this.example,
      {bool saved = false, int box = 0, int? dueAtMs, this.updatedAtMs = 0})
      : _saved = saved,
        _box = box,
        _dueAtMs = dueAtMs ?? DateTime.now().millisecondsSinceEpoch;

  bool get saved => _saved;
  set saved(bool v) {
    if (v == _saved) return;
    _saved = v;
    touch();
  }

  int get box => _box;
  set box(int v) {
    if (v == _box) return;
    _box = v;
    touch();
  }

  int get dueAtMs => _dueAtMs;
  set dueAtMs(int v) {
    if (v == _dueAtMs) return;
    _dueAtMs = v;
    touch();
  }

  /// Đánh dấu thẻ vừa được sửa.
  void touch() => updatedAtMs = DateTime.now().millisecondsSinceEpoch;

  /// Đã đến hạn ôn chưa
  bool get due => dueAtMs <= DateTime.now().millisecondsSinceEpoch;

  /// Hẹn ôn lại sau khoảng thời gian [d]
  void scheduleIn(Duration d) =>
      dueAtMs = DateTime.now().add(d).millisecondsSinceEpoch;

  /// Nhãn hiển thị: "Cần ôn ngay", "sau 25 phút", "sau 3 giờ", "sau 2 ngày"
  String get dueLabel {
    final diff = Duration(milliseconds: dueAtMs - DateTime.now().millisecondsSinceEpoch);
    if (diff.inMilliseconds <= 0) return 'Cần ôn ngay';
    if (diff.inMinutes < 60) return 'sau ${diff.inMinutes + 1} phút';
    if (diff.inHours < 24) return 'sau ${diff.inHours} giờ';
    return 'sau ${diff.inDays} ngày';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'en': en,
        'vi': vi,
        'ipa': ipa,
        'example': example,
        'saved': saved,
        'box': box,
        'dueAtMs': dueAtMs,
        'updatedAtMs': updatedAtMs,
      };

  factory VocabCard.fromJson(Map<String, dynamic> j) {
    final now = DateTime.now().millisecondsSinceEpoch;
    // dữ liệu bản cũ chỉ có 'due' (true/false), chuyển sang lịch mới
    final oldDue = j['due'] as bool? ?? true;
    return VocabCard(
      j['id'] as int,
      j['en'] as String,
      j['vi'] as String,
      j['ipa'] as String,
      j['example'] as String,
      saved: j['saved'] as bool,
      box: j['box'] as int,
      dueAtMs: (j['dueAtMs'] as int?) ?? (oldDue ? now : now + 86400000),
      updatedAtMs: (j['updatedAtMs'] as int?) ?? 0,
    );
  }
}
