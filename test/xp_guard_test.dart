import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ungdunghoctienganh/core/xp_guard.dart';

void main() {
  test('Học lại bài cũ không được XP', () {
    expect(XpGuard.lessonGain(index: 0, done: 3, gain: 50), 0);
    expect(XpGuard.lessonGain(index: 3, done: 3, gain: 50), 50);
  });

  test('XP luyện IPA không vượt trần ngày', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    expect(await XpGuard.takeIpa(1, 25), 25);
    expect(await XpGuard.takeIpa(1, 25), 5);
    expect(await XpGuard.takeIpa(1, 25), 0);
  });
}
