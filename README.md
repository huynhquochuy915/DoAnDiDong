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
| Học | 45 bài (360 câu hỏi), chia thành 3 lộ trình mục tiêu × 25 bài (Du lịch / Công việc / Học tập), 5 dạng bài tập (trắc nghiệm, ghép từ, nghe – gõ lại, sắp xếp câu, điền chỗ trống); Học vượt (Jump Ahead); XP & `XpGuard` chống cày điểm; tim hồi 4 giờ/tim; chuỗi ngày học |
| Từ vựng | Sổ từ vựng (flashcard) 4 mức nhớ (Leitner), lịch ôn theo thời gian; từ làm sai tự động vào sổ |
| Nói | Luyện phát âm 18 câu (A1/A2/B1) chấm điểm ngưỡng 80%, bảng phiên âm 39 âm IPA (15 nguyên âm + 24 phụ âm), hội thoại với AI 6 chủ đề (Pollinations / Gemini / Groq); câu trả lời soạn sẵn khi AI ngoại tuyến được gắn nhãn rõ ràng |
| Kiểm tra | Bài kiểm tra cuối khóa 30 câu theo mục tiêu (`finalTestFor`), quy đổi thang CEFR, lịch sử và thống kê kỹ năng |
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
| Dữ liệu cục bộ | `lib/database` | SQLite 14 bảng, migration v1→v5 (`tienDoMucTieu`) |
| Nội dung bài học | `lib/data/lesson_repository.dart`, `learning_tracks.dart`, `course_sync_service.dart` | Đọc 45 bài từ SQLite, 3 lộ trình × 25 bài; tải bài mới từ Firestore |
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

Bộ test tự động (12 tệp, 85 test case): `widget_test`, `upgrade_test`, `firebase_ai_test`, `expansion_test`, `cloud_sync_test`, `placement_test`, `auth_security_test`, `account_sync_telemetry_test`, `lesson_repository_test`, `leaderboard_limit_test`, `learning_tracks_test`, `xp_guard_test` và bộ test Firestore Rules (`tool/rules_test`).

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

- **Phân phối thử nghiệm iOS (Apple TestFlight):** Bản beta **PIP Học tiếng anh HUIT** (iOS 15.0+, `Internal Group: PIP`), cài trực tiếp qua TestFlight tại https://testflight.apple.com/join/NHtzCfYy không cần cáp hay máy Mac.

## 6. Phân công thành viên (Nhóm 09 – Lớp 15DHTH01 – Đề tài 19)

**Trường Đại học Công Thương TP.HCM (HUIT)** · Khoa Công nghệ thông tin · GVHD: **ThS. Đinh Thị Tâm**

| Thành viên | MSSV | Vai trò | Đóng góp chính |
|---|---|---|---|
| **Huỳnh Quốc Huy** | `2001240170` | Nhóm trưởng · Flutter, Audio/Speech & Đóng gói | Khung kiến trúc Flutter, `AppState`, TTS/STT/Haptic/Local Notification, `XpGuard`, lộ trình 3 mục tiêu, bộ kiểm thử tự động & đóng gói iOS TestFlight |
| **Phạm Hữu Hiệu** | `2001240138` | Khảo sát yêu cầu & Mô hình hóa | Khảo sát nghiệp vụ, đặc tả yêu cầu FR01–FR10 & NFR01–NFR05, mô hình hóa Use Case và rà soát ngân hàng 45 bài học / IPA |
| **Nguyễn Tuấn Khang** | `2001240193` | CSDL 14 bảng, Data Layer & Đồng bộ Cloud | Thiết kế CSDL SQLite 14 bảng chuẩn hóa 3NF (v1→v5), `DatabaseHelper`, đồng bộ 2 chiều Cloud Firestore, hàng đợi Outbox, `firestore.rules` và sơ đồ hệ thống (ERD, Class Diagram) |
| **Đoàn Tô Gia Bảo** | `2001240026` | Thiết kế UI/UX Figma & Trình bày | Thiết kế wireframe và giao diện đa màn hình trên Figma, hoàn thiện trải nghiệm người dùng và biên soạn slide thuyết trình |

Minh chứng làm việc nhóm: lịch sử commit/merge Git của từng thành viên trên các nhánh `main`, `Khang`, `Hieu`, `Bao` và nhật ký tiến độ Tuần 1–11 trong báo cáo đồ án.

## 7. Hạn chế và hướng phát triển

- Chưa có "dấu xóa" khi đồng bộ: thẻ từ vựng đã xóa ở máy này có thể xuất hiện lại từ máy khác.
- XP do máy khách tính; Firestore Rules chỉ làm chậm gian lận (tối đa 200 XP mỗi 60 giây). Hướng phát triển: Cloud Function tính XP từ lịch sử bài học.
- Crashlytics chỉ có trên Android và iOS; trên web chỉ ghi lỗi vào Firestore. Chưa dùng Firebase Analytics.
- Trạng thái ứng dụng vẫn do `RootScreen` giữ; hướng phát triển: Provider/Riverpod để tự lưu khi state thay đổi.
- `FirebaseService` còn khá lớn (đăng ký/đăng nhập/đồng bộ hồ sơ); hướng phát triển: tách thành `AuthService` và `SyncService`.
- Chưa có chế độ tối và đa ngôn ngữ chuẩn `.arb`; nội dung hiện có 45 bài (A1–A2), cần mở rộng lên trình độ B1+.
- Chưa có integration test chạy trên thiết bị cho luồng học một bài hoàn chỉnh.
