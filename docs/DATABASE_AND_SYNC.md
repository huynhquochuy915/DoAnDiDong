# Kiến trúc CSDL SQLite (14 bảng, v5) và Đồng bộ Cloud Firestore

Tài liệu mô tả tầng dữ liệu cục bộ (Offline-First) và cơ chế đồng bộ hai chiều với Firebase Cloud Firestore của ứng dụng học tiếng Anh (Nhóm 09 – HUIT).

## 1. Kiến trúc Offline-First

- **Nguồn dữ liệu tức thì (Local Primary):** Toàn bộ thao tác học bài, kiểm tra, ôn sổ từ vựng và xem thống kê đọc/ghi trực tiếp vào **14 bảng SQLite** quản lý bởi `DatabaseHelper` (`lib/database/database_helper.dart`), hoạt động mượt trên Android, iOS và Chrome Web (`sqflite_common_ffi_web` + `sqlite3.wasm`).
- **Sao lưu và đồng bộ đa thiết bị (Cloud Sync):** Khi người dùng đăng nhập Firebase Auth và có Internet, dữ liệu được đẩy ngầm lên Cloud Firestore thông qua `FirebaseService`, `HistorySyncService`, `LeaderboardService` và `CourseSyncService`.

## 2. Danh mục 14 bảng SQLite (phiên bản `_dbVersion = 5`)

| Nhóm | STT | Tên bảng | Vai trò chính |
|---|---|---|---|
| **Người dùng & Hồ sơ** | 1 | `NguoiDung` | Tài khoản cục bộ, email chuẩn hóa, mật khẩu băm PBKDF2-HMAC-SHA256 (100.000 vòng + salt 16 byte) |
| | 2 | `HoSoHocTap` | Trạng thái học: `xp`, `tim`, `thoiGianHoiTim`, `chuoi`, `baiDaXong`, `ngayHocCuoi`, `tienDoMucTieu` (JSON tiến độ 3 lộ trình), bộ đếm nhiệm vụ ngày |
| | 3 | `NhacHoc` | Cấu hình bật/tắt, giờ/phút thông báo nhắc học cục bộ theo từng người dùng |
| **Nội dung bài học** | 4 | `BaiHoc` | Kho 45 bài học (3 lộ trình × 25 bài), có cột `phienBan` phục vụ cập nhật động từ Firestore `courses` |
| | 5 | `CauHoi` | 360 câu hỏi (45 × 8 câu) đủ 5 dạng bài tập, kèm cột `tuLuuJson` |
| | 6 | `LuaChon` | Các phương án đáp án cho dạng trắc nghiệm và điền chỗ trống |
| | 7 | `CapGhepTu` | Cặp từ tiếng Anh – tiếng Việt cho bài tập nối cặp (`MatchExercise`) |
| | 8 | `TuSapXep` | Danh sách từ xáo trộn cho bài tập sắp xếp câu |
| **Từ vựng & Lịch sử** | 9 | `TuVung` | Kho từ điển gốc kèm phiên âm IPA, nghĩa tiếng Việt và câu ví dụ |
| | 10 | `SoTuVung` | Sổ từ vựng cá nhân theo thuật toán Leitner 4 hộp (`box`, `nextReview`, `capNhatMs`) |
| | 11 | `LichSuBaiHoc` | Nhật ký từng lần hoàn thành bài học (`thoiGianGiay`, `xpNhan`, `soCauDung`, `soCauSai`, `hoanHao`) |
| | 12 | `LichSuTraLoi` | Chi tiết đúng/sai theo từng câu hỏi để tổng hợp điểm yếu kỹ năng |
| | 13 | `LichSuLuyenNoi` | Nhật ký chấm điểm luyện phát âm STT ngưỡng 80% và chế độ Demo |
| | 14 | `KetQuaKiemTra` | Lịch sử bài thi đầu vào (Placement 12 câu), Học vượt và Thi cuối khóa (30 câu) |

### Lịch sử nâng cấp Schema an toàn (Migration v1 → v5)
- **v1 → v2:** Bổ sung bảng `KetQuaKiemTra` và chỉ mục phục vụ thống kê.
- **v2 → v3:** Nạp bổ sung các bài học mở rộng theo cơ chế `INSERT OR IGNORE`, tuyệt đối không `DROP` dữ liệu người dùng.
- **v3 → v4:** Thêm cột `CauHoi.tuLuuJson`, `BaiHoc.phienBan` và `SoTuVung.capNhatMs` cho tải khóa học động và hợp nhất từng thẻ từ vựng.
- **v4 → v5:** Thêm cột `HoSoHocTap.tienDoMucTieu TEXT NOT NULL DEFAULT '{}'`, nạp thêm 15 bài học (`id` 31–45) và tự động quy đổi tiến độ cũ `baiDaXong` sang lộ trình theo mục tiêu (`migrateLegacyDone`).

## 3. Ánh xạ đồng bộ 2 chiều SQLite ↔ Cloud Firestore

| Dữ liệu cục bộ (SQLite) | Đường dẫn trên Cloud Firestore | Chiến lược hợp nhất khi có xung đột |
|---|---|---|
| `HoSoHocTap`, `NhacHoc` | `users/{uid}` | `mergeProgress`: giữ `xp` và tiến độ từng mục tiêu (`doneByGoal`) lớn hơn; giữ `streak` theo ngày học gần nhất |
| `SoTuVung` | `users/{uid}/vocab_cards/{cardId}` | `mergeCards`: so sánh dấu thời gian `updatedAtMs` trên từng thẻ từ vựng, bản sửa muộn hơn thắng |
| `LichSuBaiHoc` | `users/{uid}/lesson_history/{at}_{baiHocId}` | Ghi theo `docId` cố định theo thời điểm (idempotent), chống trùng lặp |
| `KetQuaKiemTra` | `users/{uid}/test_results/{at}_{kind}` | Ghi theo `docId` cố định; xếp hàng đợi Outbox nếu mất mạng |
| `LichSuLuyenNoi` | `users/{uid}/speaking_history/{at}` | Ghi theo `docId` cố định; xếp hàng đợi Outbox nếu mất mạng |
| Hội thoại AI (tùy chọn) | `users/{uid}/ai_conversations/{at}` | Chỉ gửi khi người dùng bật cho phép lưu lịch sử AI trong Cài đặt |
| Xếp hạng tuần | `leaderboard/{uid}` | Tăng dần tối đa 200 XP mỗi 60 giây, cấm ghi đè giảm điểm |
| Kho bài học động | `courses/lesson_{id}` | Chỉ đọc; `CourseSyncService` gọi `upsertLesson` khi `version` trên Cloud mới hơn SQLite |

## 4. Hàng đợi Outbox ngoại tuyến (`HistorySyncService`)

- Khi mất mạng hoặc đồng bộ lỗi, các bản ghi lịch sử chi tiết (`lesson_history`, `test_results`, `speaking_history`, `ai_conversations`) được lưu tạm trong `SharedPreferences` dưới khóa `history_outbox_v1`.
- Hàng đợi giới hạn trần **`_maxOutbox = 200` bản ghi** theo cơ chế FIFO (bỏ bản ghi cũ nhất trong hàng đợi nếu vượt trần) để không làm phình bộ nhớ thiết bị, trong khi SQLite cục bộ vẫn lưu đầy đủ 100% lịch sử.
- Ngay khi `FirebaseService.syncStateUp()` thành công lúc có mạng lại, `flushOutbox()` tự động đẩy bù toàn bộ các mục đang chờ lên Firestore.

## 5. Tóm tắt quy tắc bảo mật (`firestore.rules`)

- `users/{uid}/**`: Chỉ tài khoản đã xác thực có `request.auth.uid == uid` mới được đọc/ghi/xóa; giới hạn `done` trong `0..45`, `doneByGoal` dạng `map`, và `xp_claims` chỉ nhận `id` bài hợp lệ `1..45`.
- `leaderboard/{uid}`: Người dùng đăng nhập được đọc; chỉ chính chủ `uid` mới được ghi kèm `updatedAt == request.time`, tăng tối đa 200 XP mỗi lần cách nhau ít nhất 60 giây.
- `courses/{docId}`: Chỉ cho phép đọc từ ứng dụng.
- `telemetry/{docId}`: Chỉ cho phép tạo mới đúng định dạng khi người dùng bật đồng ý (Opt-in), không đọc lại từ app.
- Mọi đường dẫn khác: Mặc định từ chối (`allow read, write: if false`).
