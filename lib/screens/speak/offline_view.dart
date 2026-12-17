import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';

/* ---------- Trạng thái offline ---------- */

class OfflineView extends StatelessWidget {
  final VoidCallback onRetry;
  const OfflineView({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 112,
            height: 112,
            decoration: pop(C.sky, circle: true),
            child: const Icon(Icons.wifi_off, size: 50),
          ),
          const SizedBox(height: 12),
          const Pip(size: 64, mood: 'sad'),
          Text('Bạn đang ngoại tuyến', style: ts(28, w: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
              'Luyện nói và hội thoại AI cần kết nối mạng. Sổ từ vựng và các bài học đã tải vẫn dùng được bình thường.',
              textAlign: TextAlign.center,
              style: ts(15, c: C.soft, w: FontWeight.w500)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: PopBtn('Thử lại', icon: Icons.refresh, onTap: onRetry)),
          ]),
        ]),
      );
}
