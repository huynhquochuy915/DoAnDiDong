import 'package:flutter_test/flutter_test.dart';
import 'package:ungdunghoctienganh/services/leaderboard_service.dart';

void main() {
  const step = LeaderboardService.maxXpStep;
  int next(int? published, int local) =>
      LeaderboardService.nextXp(published, local);

  test('tạo mới: không vượt quá một bước', () {
    expect(next(null, 50), 50);
    expect(next(null, 5000), step);
  });

  test('tăng dần về XP thật, mỗi lần tối đa một bước', () {
    expect(next(100, 180), 180);
    expect(next(100, 5000), 100 + step);
  });

  test('máy mới có XP thấp hơn cloud thì giữ nguyên, không giảm', () {
    expect(next(900, 40), 900);
  });
}
