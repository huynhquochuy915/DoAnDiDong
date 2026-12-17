/// Tùy chọn học tập của người dùng (chọn ở Onboarding, sửa ở Profile)
class Prefs {
  final String level, goal;
  final int minutes;
  const Prefs(this.level, this.goal, this.minutes);

  Prefs copyWith({String? level, String? goal, int? minutes}) =>
      Prefs(level ?? this.level, goal ?? this.goal, minutes ?? this.minutes);

  Map<String, dynamic> toJson() =>
      {'level': level, 'goal': goal, 'minutes': minutes};

  factory Prefs.fromJson(Map<String, dynamic> j) =>
      Prefs(j['level'] as String, j['goal'] as String, j['minutes'] as int);
}
