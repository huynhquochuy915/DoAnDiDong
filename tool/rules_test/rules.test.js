// Chạy: npm --prefix tool/rules_test install
//       firebase emulators:exec --only firestore "npm --prefix tool/rules_test test"
const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');

const now = () => firebase.firestore.FieldValue.serverTimestamp();
const entry = (xp, extra = {}) => ({
  uid: 'alice', name: 'A', xp, updatedAt: now(), xpAt: now(), ...extra,
});

// Tạo sẵn document (bỏ qua rules) với lần tăng XP cách đây `secondsAgo` giây.
const seed = (xp, secondsAgo) =>
  env.withSecurityRulesDisabled(async (ctx) => {
    const at = new Date(Date.now() - secondsAgo * 1000);
    await ctx.firestore().doc('leaderboard/alice')
      .set({ uid: 'alice', name: 'A', xp, updatedAt: at, xpAt: at });
  });
const aliceDoc = () =>
  env.authenticatedContext('alice').firestore().doc('leaderboard/alice');

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-hoctienganh',
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '../../firestore.rules'), 'utf8'),
    },
  });
});

after(async () => env.cleanup());
beforeEach(async () => env.clearFirestore());

describe('users/{uid}: tiến độ học', () => {
  const alice = () => env.authenticatedContext('alice').firestore();

  it('cho ghi done trong khoảng 0..45 và doneByGoal dạng map', async () => {
    await assertSucceeds(alice().doc('users/alice').set({
      name: 'A', done: 25, doneByGoal: { Travel: 25, Career: 12 },
    }));
  });

  it('từ chối done vượt kho bài hoặc âm hoặc không phải số nguyên', async () => {
    await assertFails(alice().doc('users/alice').set({ name: 'A', done: 46 }));
    await assertFails(alice().doc('users/alice').set({ name: 'A', done: -1 }));
    await assertFails(alice().doc('users/alice').set({ name: 'A', done: '5' }));
  });

  it('từ chối doneByGoal không phải map', async () => {
    await assertFails(alice().doc('users/alice').set({ name: 'A', doneByGoal: 7 }));
  });
});

describe('xp_claims/{uid}/lessons/{lessonId}', () => {
  const claim = (id) => env.authenticatedContext('alice').firestore()
    .doc(`xp_claims/alice/lessons/${id}`).set({ at: now() });

  it('cho nhận XP bài có id 1..45', async () => {
    await assertSucceeds(claim('1'));
    await assertSucceeds(claim('30'));
    await assertSucceeds(claim('31'));
    await assertSucceeds(claim('45'));
  });

  it('từ chối id 0, 46 và id không phải số', async () => {
    await assertFails(claim('0'));
    await assertFails(claim('46'));
    await assertFails(claim('abc'));
  });

  it('không nhận XP thay người khác', async () => {
    await assertFails(env.authenticatedContext('bob').firestore()
      .doc('xp_claims/alice/lessons/5').set({ at: now() }));
  });
});

describe('users/{uid}', () => {
  it('chủ tài khoản đọc/ghi được hồ sơ của mình', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(db.doc('users/alice').set({ name: 'A', xp: 10 }));
    await assertSucceeds(db.doc('users/alice').get());
  });

  it('không đọc/ghi được hồ sơ của người khác', async () => {
    const db = env.authenticatedContext('bob').firestore();
    await assertFails(db.doc('users/alice').get());
    await assertFails(db.doc('users/alice').set({ name: 'hack' }));
  });

  it('chưa đăng nhập thì bị chặn', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(db.doc('users/alice').get());
  });

  it('không cho lưu passwordHash', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(db.doc('users/alice').set({ name: 'A', passwordHash: 'abc' }));
  });

  it('chủ tài khoản ghi được thư mục con (lịch sử học)', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(
      db.doc('users/alice/lesson_history/h1').set({ baiHocId: 1, xpNhan: 20 }),
    );
  });
});

describe('leaderboard/{uid}', () => {
  it('tạo mới với XP trong giới hạn', async () => {
    await assertSucceeds(aliceDoc().set(entry(200)));
  });

  it('chặn tạo mới với XP quá lớn', async () => {
    await assertFails(aliceDoc().set(entry(201)));
  });

  it('chặn ghi thiếu hoặc giả mạo updatedAt', async () => {
    await assertFails(aliceDoc().set({ uid: 'alice', name: 'A', xp: 10, xpAt: now() }));
    await assertFails(aliceDoc().set(entry(10, { updatedAt: new Date(0) })));
  });

  it('chặn tạo mới với xpAt lùi về quá khứ', async () => {
    await assertFails(aliceDoc().set(entry(10, { xpAt: new Date(0) })));
  });

  it('đủ 60 giây thì tăng được tối đa 200 XP', async () => {
    await seed(100, 120);
    await assertSucceeds(aliceDoc().update({ xp: 300, updatedAt: now(), xpAt: now() }));
  });

  it('chặn tăng quá 200 XP', async () => {
    await seed(100, 120);
    await assertFails(aliceDoc().update({ xp: 301, updatedAt: now(), xpAt: now() }));
  });

  it('chặn tăng XP khi chưa đủ 60 giây', async () => {
    await seed(100, 10);
    await assertFails(aliceDoc().update({ xp: 110, updatedAt: now(), xpAt: now() }));
  });

  it('chặn tăng XP mà không cập nhật xpAt', async () => {
    await seed(100, 120);
    await assertFails(aliceDoc().update({ xp: 110, updatedAt: now() }));
  });

  it('đổi tên được trong lúc đang chờ, nhưng không được lùi xpAt', async () => {
    await seed(100, 10);
    await assertSucceeds(aliceDoc().update({ name: 'B', updatedAt: now() }));
    await assertFails(aliceDoc().update({ xpAt: new Date(0), updatedAt: now() }));
  });

  it('chặn giảm XP', async () => {
    await seed(100, 120);
    await assertFails(aliceDoc().update({ xp: 10, updatedAt: now(), xpAt: now() }));
  });

  it('không ghi điểm của người khác; ai đăng nhập cũng xem được', async () => {
    await seed(100, 120);
    const bob = env.authenticatedContext('bob').firestore();
    await assertFails(bob.doc('leaderboard/alice')
      .update({ xp: 120, updatedAt: now(), xpAt: now() }));
    await assertSucceeds(bob.doc('leaderboard/alice').get());
  });
});

describe('courses/{id}', () => {
  it('đọc được nhưng không ghi được từ app', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(db.doc('courses/lessons').get());
    await assertFails(db.doc('courses/lessons').set({ items: [] }));
  });
});

describe('xóa tài khoản', () => {
  it('chủ tài khoản xóa được hồ sơ và bảng điểm của mình', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(db.doc('users/alice').set({ name: 'A' }));
    await assertSucceeds(db.doc('leaderboard/alice').set(entry(10)));
    await assertSucceeds(db.doc('users/alice').delete());
    await assertSucceeds(db.doc('leaderboard/alice').delete());
  });

  it('không xóa được dữ liệu của người khác', async () => {
    const alice = env.authenticatedContext('alice').firestore();
    await assertSucceeds(alice.doc('users/alice').set({ name: 'A' }));
    const bob = env.authenticatedContext('bob').firestore();
    await assertFails(bob.doc('users/alice').delete());
  });
});

describe('telemetry', () => {
  const ok = (uid) => ({
    uid, type: 'event', name: 'lesson_complete', props: { lesson: 1 },
    appVersion: '1.0.0', platform: 'android', at: new Date(),
  });

  it('tạo được báo cáo của chính mình', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(db.collection('telemetry').add(ok('alice')));
  });

  it('không giả mạo uid người khác', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(db.collection('telemetry').add(ok('bob')));
  });

  it('chặn thêm trường lạ (ví dụ email)', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertFails(db.collection('telemetry').add({ ...ok('alice'), email: 'a@a.com' }));
  });

  it('không đọc được từ ứng dụng', async () => {
    const db = env.authenticatedContext('alice').firestore();
    await assertSucceeds(db.collection('telemetry').add(ok('alice')));
    await assertFails(db.collection('telemetry').get());
  });
});
