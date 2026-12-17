// Nạp bài học lên Firestore (collection `courses`) bằng Admin SDK (bỏ qua Firestore Rules).
// Cách dùng:
//   1. dart run tool/export_lessons.dart            (tạo tool/lessons.json)
//   2. Firebase Console -> Project settings -> Service accounts -> Generate new private key
//      lưu thành tool/serviceAccount.json  (KHÔNG commit file này)
//   3. npm i firebase-admin && node tool/seed_courses.js
// Muốn cập nhật nội dung một bài: sửa lessons.json, TĂNG `version` của bài đó rồi chạy lại.
// Ứng dụng tự tải về bài có version mới hơn bản đang lưu trong SQLite.
const admin = require('firebase-admin');
admin.initializeApp({ credential: admin.credential.cert(require('./serviceAccount.json')) });
const lessons = require('./lessons.json');

(async () => {
  const db = admin.firestore();
  const batch = db.batch();
  lessons.forEach((l) => batch.set(db.doc(`courses/lesson_${l.id}`), l));
  await batch.commit();
  console.log(`Đã nạp ${lessons.length} bài lên collection courses`);
})();
