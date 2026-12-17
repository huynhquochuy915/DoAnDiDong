# Nhật ký nâng cấp đồ án

## Đợt nâng cấp 5: lộ trình riêng theo mục tiêu học
- Mục tiêu Du lịch / Công việc / Học tập cho ba lộ trình khác nhau (`lib/data/learning_tracks.dart`), mỗi lộ trình 25 bài = 5 phần × 5 bài: 10 bài đầu dùng chung, 10 bài giữa riêng, 5 bài cuối mở rộng dùng chung (đủ cả 45 bài của kho).
- Thêm 15 bài mới (`lib/data/lesson_seed_tracks.dart`, id 31-45), mỗi mục tiêu 5 bài. Kho bài dùng chung nên id bài trong SQLite/Firestore/`xp_claims` không đổi.
- Tiến độ theo từng mục tiêu: `AppState.doneByGoal` (lưu SQLite cột `tienDoMucTieu`, đẩy lên Firestore `doneByGoal`). `done` là số bài đã xong trong lộ trình đang chọn. Đổi mục tiêu ở Cài đặt gọi `switchGoal`: lưu tiến độ cũ, nạp tiến độ mới, phần dùng chung vẫn được tính.
- Gộp đám mây (`mergeProgress`) lấy số lớn hơn **theo từng mục tiêu**, không để số bài của lộ trình này đè sang lộ trình khác.
- Người dùng cũ: SQLite lên **v5** tự thêm 15 bài, thêm cột tiến độ và quy đổi `baiDaXong` sang thứ tự lộ trình (`migrateLegacyDone`). Tài liệu Firestore cũ không có `doneByGoal` cũng được quy đổi khi đọc. Lộ trình Du lịch giữ nguyên thứ tự cũ tới bài 14 nên người học Du lịch không bị lệch.
- Học vượt: đề 8 câu lấy từ chính các bài bị bỏ qua (không còn đề cố định về chủ đề cơ bản); thưởng 20 XP + 4 XP mỗi bài bỏ qua (tối đa 100); `HomeScreen` chia phần đều 5 bài, mốc học vượt ở đầu mỗi phần.
- Kiểm tra cuối khóa: 20 câu nền tảng + 10 câu riêng cho từng mục tiêu (`finalTestFor`).
- `firestore.rules`: id bài `xp_claims` cho phép 1-45; hồ sơ người dùng chỉ nhận `done` là số nguyên 0..45 và `doneByGoal` là map.
- Test mới `test/learning_tracks_test.dart`, thêm ca luật trong `tool/rules_test/rules.test.js`; cập nhật số bài ở `expansion_test`, `cloud_sync_test`.

> Đợt này **chưa được biên dịch hay chạy test**. Cần làm: `flutter pub get`, `flutter analyze`, `flutter test`, chạy test luật bằng Emulator, và phát hành app **rồi mới** Publish `firestore.rules`.
>
> Chưa làm được (cần dịch vụ trả phí): xác minh XP/điểm bằng Cloud Functions. Luật hiện chỉ làm chậm gian lận, không chặn hẳn.

## Đợt nâng cấp 4: giới hạn tốc độ bảng xếp hạng và Crashlytics
- `firestore.rules`: ghi bảng xếp hạng phải kèm `updatedAt = request.time`; XP tăng tối đa 200 mỗi lần, cách nhau ít nhất 60 giây (`xpAt`).
- `LeaderboardService.publish`: tăng XP dần theo đúng giới hạn, tự ghi tiếp phần còn lại.
- Crashlytics (Android/iOS), chỉ bật khi người dùng đồng ý (`lib/services/crash_reporter.dart`).
- `FirebaseService`: nạp app mặc định trên Android trước khi khởi tạo cấu hình lúc chạy.

> Đợt này **chưa được biên dịch hay chạy test**. Cần làm:
> 1. `flutter pub get`, `flutter analyze`, `flutter test`.
> 2. Test rules bằng Emulator (`tool/rules_test`).
> 3. Phát hành app mới **rồi mới** Publish `firestore.rules` (app cũ sẽ không tăng được XP).
> 4. Bật Crashlytics trong Firebase Console; thêm `ios/Runner/GoogleService-Info.plist` nếu build iOS.

## Đợt nâng cấp 3: bài kiểm tra đầu vào
- `lib/data/placement_data.dart`: bộ 12 câu (6 A1 + 6 A2) và hàm chấm `gradePlacement`, `placementShouldStop` (thuần Dart, có test).
- `lib/screens/auth/placement_test_screen.dart`: màn hình giới thiệu, làm bài (có câu nghe bằng TTS, nút "Tôi không biết") và kết quả.
- `onboarding_screen.dart`: thay hộp thoại 3 câu cũ bằng nút mở bài kiểm tra; `onDone` nhận thêm `startLesson`.
- `root_screen.dart`: áp dụng `startLesson` vào `s.done` để mở khóa các bài trước bài bắt đầu.
- Quy tắc: A2 nếu đúng >= 5/6 câu A1 và >= 4/6 câu A2 (bắt đầu bài 8); A1 vững (>= 5 câu A1) bắt đầu bài 4; còn lại bắt đầu bài 1. Đúng <= 2/6 câu A1 thì dừng sớm.
- Test mới: `test/placement_test.dart` (13 ca).

> Bản này **chưa được biên dịch** trong môi trường tạo ra nó. Sau khi giải nén hãy chạy:
> `flutter pub get`, `flutter analyze`, `flutter test`, rồi báo lại lỗi (nếu có).

## Đợt nâng cấp 2

### Quản lý tài khoản (`lib/services/account_service.dart`, `lib/screens/profile/account_card.dart`)
- **Quên mật khẩu** (`sendPasswordResetEmail`) ngay trên màn hình đăng nhập.
- **Xác thực email**: gửi email, kiểm tra lại trạng thái.
- **Đổi mật khẩu**: kiểm tra mật khẩu cũ, đổi trên Firebase Auth rồi mới đổi trong SQLite để hai nơi luôn khớp.
- **Xóa tài khoản**: xóa dữ liệu Firestore (`users/{uid}` và các thư mục con, `leaderboard/{uid}`), tài khoản Firebase Auth và SQLite.
- Quyền riêng tư: chính sách trong app, bật/tắt báo cáo lỗi, bật/tắt lưu hội thoại AI lên đám mây.

### Nội dung bài học không còn cứng trong code
- `lesson_seed.dart` (dữ liệu gốc) + `LessonRepository` đọc từ SQLite + `CourseSyncService` tải bài mới từ Firestore `courses`.
- SQLite nâng lên **v4** (`CauHoi.tuLuuJson`, `BaiHoc.phienBan`, `SoTuVung.capNhatMs`), có migration từ v3.
- `tool/export_lessons.dart` và `tool/seed_courses.js` để nạp/cập nhật bài lên Firestore.

### Đồng bộ
- `VocabCard.updatedAtMs` tự cập nhật; hợp nhất theo từng thẻ bằng thời điểm sửa.
- Lịch sử học ghi với id cố định (không trùng) và có **hàng đợi gửi lại** khi mất mạng (`HistorySyncService`).
- Thanh thông báo đồng bộ lỗi kèm nút Thử lại; bảng xếp hạng ghi riêng để không làm hỏng cả đợt đồng bộ.

### Theo dõi lỗi và hành vi người dùng (`lib/services/telemetry_service.dart`)
- Bắt lỗi chưa xử lý và sự kiện chính, gửi theo lô lên Firestore `telemetry`, **chỉ khi người dùng đồng ý**.
- `firestore.rules` có quy tắc `telemetry` (chỉ tạo, đúng định dạng) và cho chủ tài khoản xóa dữ liệu của mình.

### Chất lượng mã nguồn
- Tách `LeaderboardService` và `HistorySyncService` khỏi `FirebaseService` (giảm hơn 190 dòng); `FirebaseService` giữ API cũ nên chỗ gọi không đổi.
- Thay các `debugPrint` trong catch bằng `logError` có ngữ cảnh.
- Test mới: `lesson_repository_test`, `account_sync_telemetry_test`; cập nhật `auth_security_test`; thêm test Rules (xóa tài khoản, telemetry).

### Trải nghiệm và khả năng tiếp cận
- Nhãn trợ năng (Semantics) cho thanh điều hướng, nút, thanh chỉ số, đáp án trắc nghiệm, nút nghe, nút quay lại.
- Giới hạn cỡ chữ hệ thống 100–130%; nhãn "ngoại tuyến · câu trả lời soạn sẵn (không phải AI)" cho gia sư dự phòng.
- Bỏ người dùng giả trên bảng xếp hạng; icon riêng cho Android, iOS, Web.

### Chưa làm
- Provider/Riverpod (trạng thái vẫn do `RootScreen` giữ), tách `AuthService`/`SyncService` hoàn chỉnh.
- Chế độ tối, đa ngôn ngữ `.arb`, integration test, Firebase Crashlytics/Analytics bản native.
- "Dấu xóa" khi đồng bộ thẻ từ vựng; Cloud Function tính XP phía máy chủ.

## Đợt nâng cấp 1 (đã gửi trước đó)
Bảo mật và xác thực (bỏ `passwordHash` trên Firestore, PBKDF2, tách luồng đăng ký/đăng nhập, Firestore Rules),
đóng gói Android + iOS (Info.plist, thông báo, CI), cấu hình Firebase mới `hoctienganh-nhom9`, README.

## Việc cần làm thủ công
1. Dán `firestore.rules` mới vào Firebase Console → Rules → **Publish** (có thêm quy tắc xóa và `telemetry`).
2. Điền bảng phân công và ảnh chụp màn hình trong README; đưa code lên GitHub để có commit của từng thành viên.
3. (Tùy chọn) Nạp bài học lên Firestore theo hướng dẫn trong README.
4. Máy đã cài bản cũ: **gỡ app rồi cài lại** (SQLite nâng cấp lên v4; cấu hình Firebase cũ đã lưu có thể làm app nối nhầm project).
