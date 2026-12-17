# Ứng dụng học tiếng Anh (Flutter)

Ứng dụng di động giúp người học tiếng Anh sơ cấp (A1–A2) học từ vựng, nghe – nói – viết theo lộ trình
bài học ngắn kiểu trò chơi hóa (XP, tim, chuỗi ngày học), có luyện phát âm, hội thoại với gia sư AI và bảng
xếp hạng. Ứng dụng **offline‑first**: mọi tính năng học chạy bằng SQLite trên máy; khi có mạng thì đồng bộ lên
Firebase để dùng trên nhiều thiết bị. Chạy trên **Android và iPhone** từ một mã nguồn Flutter.

## 1. Bài toán và đối tượng người dùng

- **Bài toán:** người học Việt Nam thường bỏ dở vì thiếu động lực và không có ai sửa phát âm, ngữ pháp.
- **Đối tượng:** học sinh, sinh viên, người đi làm mới bắt đầu (A1–A2), học 5–15 phút mỗi ngày trên điện thoại.
- **Giải pháp:** bài học ngắn nhiều dạng bài tập, nhắc học mỗi ngày, ôn từ vựng theo mức nhớ, luyện nói có chấm điểm
  và gia sư AI hội thoại.

## 2. Chức năng

| Nhóm | Chức năng |
|---|---|
| Đầu vào | Bài kiểm tra đầu vào 12 câu (ngữ pháp, từ vựng, đọc, nghe) xếp trình độ A1/A2 khi mở app lần đầu; dừng sớm nếu phần A1 còn khó; mở khóa lộ trình từ bài phù hợp |
| Học | 30 bài, 240 câu hỏi, 5 dạng bài tập (trắc nghiệm, ghép từ, nghe – gõ lại, sắp xếp câu, điền chỗ trống); XP; tim hồi theo thời gian thật; chuỗi ngày học |
| Từ vựng | Sổ từ vựng (flashcard) 4 mức nhớ, lịch ôn theo thời gian; từ làm sai tự động vào sổ |
| Nói | Luyện phát âm có chấm điểm, bảng phiên âm IPA, hội thoại với AI (Pollinations / Gemini / Groq); câu trả lời soạn sẵn khi AI ngoại tuyến được gắn nhãn rõ ràng |
| Kiểm tra | Bài kiểm tra cuối khóa, lịch sử và thống kê kỹ năng |
| Tài khoản | Đăng ký, đăng nhập, **quên mật khẩu**, **xác thực email**, **đổi mật khẩu**, **xóa tài khoản** |
| Cá nhân | Mục tiêu học, nhắc học hằng ngày (Android và iOS), thống kê, bảng xếp hạng |
| Quyền riêng tư | Chính sách quyền riêng tư trong app; bật/tắt báo cáo lỗi, bật/tắt lưu hội thoại AI lên đám mây |

## 3. Kiến trúc

```mermaid
flowchart LR
  UI[Screens / Widgets] --> STO[Storage]
  UI --> LR[LessonRepository]
  LR --> DB[(SQLite · 14 bảng<br/>DatabaseHelper)]
  STO --> DB
  STO --> FS[FirebaseService<br/>khởi tạo · đồng bộ hồ sơ]
  FS --> HS[HistorySyncService<br/>lịch sử + hàng đợi]
  FS --> LB[LeaderboardService]
  UI --> ACC[AccountService]
  UI --> TEL[TelemetryService]
  CS[CourseSyncService] --> LR
  FS <--> FB[(Firebase Auth<br/>Cloud Firestore)]
  HS --> FB
  LB --> FB
  ACC --> FB
  TEL --> FB
  CS --> FB
  UI --> AI[AiChatService] --> API[Pollinations / Gemini / Groq]
```

| Tầng | File chính | Nhiệm vụ |
|---|---|---|
| Giao diện | `lib/screens`, `lib/widgets` | Màn hình, widget dùng lại, nhãn trợ năng |
| Dữ liệu cục bộ | `lib/database` | SQLite 14 bảng, migration v1→v4 |
| Nội dung bài học | `lib/data/lesson_repository.dart`, `course_sync_service.dart` | Đọc bài từ SQLite; tải bài mới từ Firestore |
| Đồng bộ | `lib/firebase/firebase_service.dart`, `lib/data/merge.dart`, `lib/services/history_sync_service.dart` | Hồ sơ, sổ từ vựng, lịch sử |
| Tài khoản | `lib/services/account_service.dart`, `lib/core/password_hasher.dart` | Quên/đổi mật khẩu, xác thực, xóa tài khoản |
| Theo dõi | `lib/services/telemetry_service.dart`, `crash_reporter.dart` | Báo cáo lỗi và sự kiện sử dụng (cần đồng ý) |

### Nội dung bài học không còn cứng trong code
- `lib/data/lesson_seed.dart` chứa dữ liệu gốc, chỉ dùng để nạp SQLite lần đầu và làm dự phòng.
- Màn hình học đọc bài qua `lessons` → `LessonRepository` → **SQLite** (5 bảng `BaiHoc`, `CauHoi`, `LuaChon`, `CapGhepTu`, `TuSapXep`).
- Khi có mạng, `CourseSyncService` đọc `courses/lesson_<id>` trên Firestore và ghi vào SQLite nếu `version` mới hơn.
  **Thêm hoặc sửa bài không cần phát hành lại ứng dụng:**
  1. `dart run tool/export_lessons.dart` → tạo `tool/lessons.json` (sửa/thêm bài, tăng `version`).
  2. Tải khóa dịch vụ (Project settings → Service accounts) lưu thành `tool/serviceAccount.json` (không commit).
  3. `npm i firebase-admin && node tool/seed_courses.js`.

### Đồng bộ nhiều thiết bị
- Id document trên cloud luôn là `uid` Firebase Auth. Chưa đăng nhập cloud thì chỉ lưu local.
- **Từng thẻ từ vựng** có `updatedAtMs` (tự cập nhật khi đổi `box`, `saved` hoặc lịch ôn): bản sửa muộn hơn thắng.
  XP và số bài lấy giá trị lớn hơn; chuỗi ngày học theo phía học gần nhất.
- Lịch sử học ghi theo **id cố định** (ghi lại nhiều lần không bị trùng). Khi mất mạng, bản ghi được xếp **hàng đợi**
  (SharedPreferences) và tự gửi lại ở lần đồng bộ thành công kế tiếp.
- Đồng bộ lỗi: hiện thanh thông báo "Dữ liệu đang lưu trên máy" kèm nút **Thử lại** và tự thử lại sau 15 s, 30 s, 45 s.

### Bảo mật
- Mật khẩu do **Firebase Auth** quản lý, không lưu mật khẩu hay mã băm mật khẩu trên Firestore.
- Mật khẩu lưu cục bộ băm **PBKDF2‑HMAC‑SHA256** với salt ngẫu nhiên; hash SHA‑256 cũ tự nâng cấp khi đăng nhập.
- API key AI lưu trong kho mã hóa của hệ điều hành (`flutter_secure_storage`).
- `firestore.rules`: `users/{uid}` chỉ chủ tài khoản truy cập; bảng xếp hạng chỉ cho XP tăng (tối đa 200 XP/lần, cách nhau ít nhất 60 giây; chỉ làm chậm gian lận);
  `courses` chỉ đọc; `telemetry` chỉ được tạo, đúng định dạng, không đọc lại từ app; chủ tài khoản được xóa dữ liệu của mình.
- Có test Firestore Rules bằng Emulator (`tool/rules_test`).

### Theo dõi lỗi và hành vi người dùng
`TelemetryService` bắt lỗi chưa xử lý (`FlutterError.onError`, `PlatformDispatcher.onError`) và các sự kiện chính
(`app_open`, `login`, `signup`, `lesson_complete`, `password_changed`, `account_deleted`), gửi theo lô lên Firestore
(`telemetry`). **Chỉ hoạt động khi người dùng đồng ý** (hộp thoại lần đầu, bật/tắt trong Cài đặt). Không gửi tên, email,
mật khẩu hay nội dung hội thoại; lỗi trùng trong 5 phút chỉ ghi một lần. Trên Android và iOS, lỗi và sự cố văng app còn được gửi
tới Firebase Crashlytics (cùng một lựa chọn đồng ý). Chưa dùng Firebase Analytics.

### Trải nghiệm và khả năng tiếp cận
- Nhãn đọc cho trình đọc màn hình (TalkBack/VoiceOver) ở thanh điều hướng, nút bấm, thanh chỉ số, đáp án trắc nghiệm, nút nghe.
- Cỡ chữ theo cài đặt hệ thống (giới hạn 130% để giao diện không vỡ); vùng bấm tối thiểu 48 px.
- Thông báo lỗi và đồng bộ dạng "live region"; bảng xếp hạng không còn người dùng giả khi chưa kết nối.
- Có icon riêng cho Android, iOS, Web; tên hiển thị "Học Tiếng Anh".

## 4. Ảnh chụp màn hình

> Thêm ảnh vào thư mục `docs/img/` rồi cập nhật đường dẫn bên dưới.

| Đăng nhập | Quên mật khẩu | Trang học | Bài tập | Luyện nói | Cài đặt tài khoản | Xếp hạng |
|---|---|---|---|---|---|---|
| ![](docs/img/login.png) | ![](docs/img/forgot.png) | ![](docs/img/home.png) | ![](docs/img/lesson.png) | ![](docs/img/speak.png) | ![](docs/img/account.png) | ![](docs/img/leaderboard.png) |

## 5. Cài đặt và cấu hình Firebase

1. Cài Flutter SDK, mở thư mục chứa `pubspec.yaml`, chạy `flutter pub get`.
2. Tạo project trên [Firebase Console](https://console.firebase.google.com), bật **Authentication → Email/Password**
   và **Firestore Database**.
3. Cấu hình Firebase: thay giá trị mặc định trong `lib/firebase/firebase_options.dart` (khối `web`, `android`, `ios`),
   hoặc truyền bằng `--dart-define` (`FIREBASE_WEB_API_KEY`, `FIREBASE_IOS_APP_ID`, ...). Nên giới hạn API key theo ứng dụng.
4. Áp dụng quy tắc bảo mật: **Firestore Database → Rules**, dán nội dung `firestore.rules` rồi **Publish**.
5. (Tùy chọn) Nạp nội dung bài học lên Firestore theo mục "Nội dung bài học" ở trên.
6. (Tùy chọn) Khóa AI: nhập trong phần cài đặt AI của ứng dụng, hoặc
   `flutter run --dart-define=GEMINI_API_KEY=... --dart-define=GROQ_API_KEY=...` (chỉ nên dùng khi phát triển).
7. Chạy: `flutter run` (khuyến nghị thiết bị Android/iPhone thật để dùng micro, TTS và thông báo).

### Kiểm thử

```bash
flutter analyze
flutter test

# Test Firestore Rules bằng Firebase Emulator (cần Node.js và Firebase CLI)
npm --prefix tool/rules_test install
firebase emulators:exec --only firestore "npm --prefix tool/rules_test test"
```

Bộ test: `widget_test` (logic học, băm mật khẩu), `auth_security_test` (đăng ký/đăng nhập, hợp nhất đồng bộ),
`lesson_repository_test` (đọc bài từ SQLite, cập nhật bài), `account_sync_telemetry_test` (đổi mật khẩu, xóa tài khoản,
hàng đợi lịch sử, theo dõi lỗi), `cloud_sync_test`, `upgrade_test`, `expansion_test`, `firebase_ai_test`, và test Rules.

### Đóng gói cho Android và iPhone (iOS)

| | Android | iPhone (iOS) |
|---|---|---|
| Mã định danh | `vn.edu.huit.nhom9.hoctienganh` | `vn.edu.huit.nhom9.hoctienganh` |
| Máy dùng để build | Windows / macOS / Linux | **macOS có Xcode** (hoặc GitHub Actions) |
| Lệnh build | `flutter build apk --release` | `flutter build ios --release` |
| Ký ứng dụng | keystore (`android/key.properties`) | chứng chỉ Apple (Xcode → Signing & Capabilities) |

- **Android:** tạo keystore bằng `keytool`, sao chép `android/key.properties.example` thành `android/key.properties`, rồi
  `flutter build apk --release` (file ở `build/app/outputs/flutter-apk/app-release.apk`).
- **iPhone:** mở `ios/Runner.xcworkspace` bằng Xcode, chọn Team, cắm iPhone, bật Developer Mode, chạy `flutter run --release`.
  Apple ID miễn phí: ứng dụng hết hạn sau 7 ngày. Không có Mac: workflow `.github/workflows/build.yml` build IPA chưa ký trên
  GitHub Actions (ký bằng Sideloadly).
- Đã chuẩn bị cho iOS: quyền micro và nhận diện giọng nói trong `Info.plist`, thông báo nhắc học (Darwin), `AppDelegate`.

## 6. Phân công thành viên

| Thành viên | MSSV | Nhiệm vụ | Đóng góp chính |
|---|---|---|---|
| [Họ tên] | [MSSV] | [Nhóm trưởng · ...] | [...] |
| [Họ tên] | [MSSV] | [...] | [...] |
| [Họ tên] | [MSSV] | [...] | [...] |

Minh chứng làm việc nhóm: lịch sử commit Git của từng thành viên, bảng công việc (Trello/Nhật ký) — bổ sung liên kết tại đây.

## 7. Hạn chế và hướng phát triển

- Chưa có "dấu xóa" khi đồng bộ: thẻ từ vựng đã xóa ở máy này có thể xuất hiện lại từ máy khác.
- XP do máy khách tính; Firestore Rules chỉ làm chậm gian lận (tối đa 200 XP mỗi 60 giây). Hướng phát triển: Cloud Function tính XP từ lịch sử bài học.
- Crashlytics chỉ có trên Android và iOS; trên web chỉ ghi lỗi vào Firestore. Chưa dùng Firebase Analytics.
- Trạng thái ứng dụng vẫn do `RootScreen` giữ; hướng phát triển: Provider/Riverpod để tự lưu khi state thay đổi.
- `FirebaseService` còn khá lớn (đăng ký/đăng nhập/đồng bộ hồ sơ); hướng phát triển: tách thành `AuthService` và `SyncService`.
- Chưa có chế độ tối và đa ngôn ngữ chuẩn `.arb`; nội dung mới có 30 bài (A1–A2), cần mở rộng lên B1 và bài kiểm tra đầu vào.
- Chưa có integration test chạy trên thiết bị cho luồng học một bài hoàn chỉnh.
