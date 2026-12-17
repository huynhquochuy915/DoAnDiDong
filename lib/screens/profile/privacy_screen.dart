import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/phone_frame.dart';

/// Chính sách quyền riêng tư: nói rõ dữ liệu nào được lưu ở đâu và người dùng kiểm soát thế nào.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const PhoneFrame(child: PrivacyScreen()),
      ));

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Semantics(
            header: true, child: Text(t, style: ts(17, w: FontWeight.w800))),
      );

  Widget _p(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t, style: ts(14, h: 1.4)),
      );

  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          decoration: const BoxDecoration(
            color: C.sky,
            border: Border(bottom: BorderSide(color: C.ink, width: 2.5)),
          ),
          child: Row(children: [
            IconButton(
              tooltip: 'Quay lại',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            Expanded(
                child: Text('Chính sách quyền riêng tư',
                    style: ts(18, w: FontWeight.w800))),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
            _h('1. Dữ liệu chúng tôi lưu'),
            _p('Hồ sơ học tập (tên, email, mục tiêu, XP, chuỗi ngày học), sổ từ vựng, '
                'lịch sử bài học, bài kiểm tra và luyện nói. Mật khẩu do Firebase Authentication '
                'quản lý; ứng dụng không lưu mật khẩu thô ở bất cứ đâu.'),
            _h('2. Dữ liệu lưu ở đâu'),
            _p('Trên máy của bạn (SQLite) và, khi bạn đăng nhập, trên Google Firebase '
                '(Authentication, Cloud Firestore) để đồng bộ giữa các thiết bị. Mỗi tài khoản '
                'chỉ đọc và ghi được dữ liệu của chính mình nhờ quy tắc bảo mật Firestore.'),
            _h('3. Hội thoại với gia sư AI'),
            _p('Câu bạn nhập được gửi tới dịch vụ AI bạn chọn (Pollinations, Google Gemini hoặc Groq) '
                'để tạo câu trả lời. Đừng nhập thông tin cá nhân nhạy cảm. Bạn có thể tắt việc '
                'lưu lịch sử hội thoại lên đám mây trong Hồ sơ → Cài đặt → Quyền riêng tư. '
                'Khóa API của bạn chỉ lưu trên máy, trong kho mã hóa của hệ điều hành.'),
            _h('4. Báo cáo lỗi và thống kê sử dụng'),
            _p('Chỉ khi bạn đồng ý. Gồm loại lỗi, thời điểm, phiên bản ứng dụng, hệ điều hành và '
                'một số sự kiện cơ bản (ví dụ: hoàn thành bài học). Trên Android và iOS, báo cáo lỗi '
                'và sự cố văng app được gửi thêm tới Google Firebase Crashlytics, kèm dòng máy, '
                'phiên bản hệ điều hành và mã cài đặt ngẫu nhiên. Ứng dụng không chủ động đính '
                'kèm tên, email, mật khẩu hay nội dung hội thoại. Bạn có thể bật hoặc tắt bất cứ lúc nào.'),
            _h('5. Quyền của bạn'),
            _p('Bạn có thể đổi mật khẩu, tắt các mục thu thập dữ liệu và xóa tài khoản trong '
                'Hồ sơ → Cài đặt. Khi xóa tài khoản, dữ liệu học trên máy và trên Firestore bị xóa '
                'vĩnh viễn. Báo cáo lỗi ẩn danh đã gửi (nếu có) không gắn với tên hay email của bạn.'),
            _h('6. Liên hệ'),
            _p('Đồ án học phần của nhóm sinh viên. Mọi thắc mắc về dữ liệu, vui lòng liên hệ '
                'nhóm phát triển qua giảng viên hướng dẫn.'),
          ]),
        ),
      ]);
}
