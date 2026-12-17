
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
 
import 'package:ungdunghoctienganh/core/constants.dart';
import 'package:ungdunghoctienganh/core/password_hasher.dart';
import 'package:ungdunghoctienganh/database/models/nguoi_dung_model.dart';
import 'package:ungdunghoctienganh/models/app_state.dart';
import 'package:ungdunghoctienganh/models/prefs.dart';
 
AppState _newState({int hearts = 5, int streak = 0, String lastStudy = ''}) =>
    AppState(
      name: 'Test',
      prefs: const Prefs('Beginner', 'Travel', 10),
      xp: 0,
      hearts: hearts,
      streak: streak,
      done: 0,
      lastStudy: lastStudy,
      loggedIn: true,
      cards: [],
    );
 
void main() {
  test('TC1 - Ngưỡng phát âm 80% (isPassing)', () {
    expect(kPassPercent, 80);
    expect(isPassing(4, 5), isTrue); // đúng 80%
    expect(isPassing(5, 5), isTrue);
    expect(isPassing(3, 5), isFalse); // 60%
    expect(isPassing(0, 0), isFalse); // không có từ nào
  });
 
  test('TC2 - Tính chuỗi Streak (recordStudy)', () {
    final now = DateTime.now();
    final today = AppState.dayOf(now);
    final yesterday = AppState.dayOf(now.subtract(const Duration(days: 1)));
    final threeDaysAgo = AppState.dayOf(now.subtract(const Duration(days: 3)));
 
    // học liên tiếp: chuỗi +1
    final a = _newState(streak: 4, lastStudy: yesterday)..recordStudy();
    expect(a.streak, 5);
    expect(a.lastStudy, today);
 
    // bỏ lỡ ngày: chuỗi về 1
    final b = _newState(streak: 9, lastStudy: threeDaysAgo)..recordStudy();
    expect(b.streak, 1);
 
    // học lần nữa trong cùng ngày: không đổi
    final c = _newState(streak: 5, lastStudy: today)..recordStudy();
    expect(c.streak, 5);
  });
 
  test('TC3 - Trừ tim và hồi tim 4 giờ/tim, tối đa 5 (loseHeart, regenHearts)', () {
    expect(AppState.maxHearts, 5);
    expect(AppState.heartInterval, const Duration(hours: 4));
 
    // sai 1 câu khi đang đầy tim: còn 4 tim và bắt đầu đếm giờ hồi
    final s = _newState();
    s.loseHeart();
    expect(s.hearts, 4);
    expect(s.thoiGianHoiTim, isNot(0));
 
    // hết tim thì không âm
    final z = _newState(hearts: 0);
    z.loseHeart();
    expect(z.hearts, 0);
 
    // chưa đủ 4 giờ: không hồi
    final t0 = DateTime(2026, 1, 1, 8, 0);
    final p = _newState(hearts: 3)..thoiGianHoiTim = t0.millisecondsSinceEpoch;
    expect(p.regenHearts(t0.add(const Duration(hours: 1))), isFalse);
    expect(p.hearts, 3);
 
    // qua 4 giờ rưỡi: hồi đúng 1 tim, mốc đếm dịch thêm 4 giờ
    expect(p.regenHearts(t0.add(const Duration(hours: 4, minutes: 30))), isTrue);
    expect(p.hearts, 4);
    expect(p.thoiGianHoiTim,
        t0.add(const Duration(hours: 4)).millisecondsSinceEpoch);
 
    // qua rất lâu: đầy 5 tim, không vượt, mốc về 0
    final q = _newState(hearts: 1)..thoiGianHoiTim = t0.millisecondsSinceEpoch;
    q.regenHearts(t0.add(const Duration(days: 3)));
    expect(q.hearts, 5);
    expect(q.thoiGianHoiTim, 0);
  });
 
  test('TC4 - Băm mật khẩu PBKDF2 có salt (PasswordHasher)', () async {
    PasswordHasher.iterations = 1000; // hạ số vòng lặp để test chạy nhanh
    final h = await PasswordHasher.hash('123456');
    expect(h.startsWith('pbkdf2-sha256:'), isTrue);
    expect(h, isNot(contains('123456'))); // không lưu mật khẩu thô

    // cùng mật khẩu nhưng salt ngẫu nhiên khác nhau -> chuỗi băm khác nhau
    final h2 = await PasswordHasher.hash('123456');
    expect(h2, isNot(h));

    // đúng mật khẩu thì khớp, sai mật khẩu thì không
    expect(await PasswordHasher.verify('123456', h, email: 'a@gmail.com'), isTrue);
    expect(await PasswordHasher.verify('654321', h, email: 'a@gmail.com'), isFalse);

    // hash SHA-256 cũ vẫn đăng nhập được (email không phân biệt hoa/thường) và được đánh dấu băm lại
    final legacy = sha256.convert(utf8.encode('a@gmail.com:123456')).toString();
    expect(await PasswordHasher.verify('123456', legacy, email: 'A@Gmail.com '), isTrue);
    expect(PasswordHasher.needsRehash(legacy), isTrue);
    expect(PasswordHasher.needsRehash(h), isFalse);

    expect(normalizeEmail('  User@Mail.COM '), 'user@mail.com');
  });

  test('TC5 - Model NguoiDung chuyển đổi Map <-> đối tượng (toMap, fromMap)', () {
    const u = NguoiDungModel(
      id: 7,
      ten: 'Huy',
      email: 'huy@example.com',
      matKhauHash: 'abc',
      ngayTao: '2026-10-15',
      dangDangNhap: true,
    );
    final m = u.toMap();
    expect(m['dangDangNhap'], 1); // bool lưu INTEGER 0/1 trong SQLite
    expect(m['id'], 7);
 
    final back = NguoiDungModel.fromMap(m);
    expect(back.id, 7);
    expect(back.ten, 'Huy');
    expect(back.email, 'huy@example.com');
    expect(back.dangDangNhap, isTrue);
 
    // chưa có id (bản ghi mới) thì không đưa id vào map để SQLite tự tăng
    const n = NguoiDungModel(
        ten: 'A', email: 'a@a.com', matKhauHash: 'x', ngayTao: '2026-10-15');
    expect(n.toMap().containsKey('id'), isFalse);
    expect(n.toMap()['dangDangNhap'], 0);
  });
}
 