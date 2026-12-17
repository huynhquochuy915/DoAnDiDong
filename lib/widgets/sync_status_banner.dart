import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../firebase/firebase_service.dart';

/// Thanh thông báo khi đồng bộ đám mây gặp lỗi (mất mạng, bị từ chối...).
/// Người dùng luôn biết dữ liệu đang chỉ lưu trên máy và có nút "Thử lại".
class SyncStatusBanner extends StatelessWidget {
  final VoidCallback onRetry;
  const SyncStatusBanner({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<FirebaseSyncStatus>(
        valueListenable: FirebaseService.instance.status,
        builder: (context, st, _) {
          if (st.state != FirebaseConnectionState.error) {
            return const SizedBox.shrink();
          }
          return Semantics(
            liveRegion: true,
            container: true,
            label: 'Đồng bộ lỗi. ${st.message}',
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: C.warning,
              child: Row(children: [
                const Icon(Icons.cloud_off, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Dữ liệu đang lưu trên máy. ${st.message}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(12, w: FontWeight.w700),
                  ),
                ),
                TextButton(onPressed: onRetry, child: const Text('Thử lại')),
              ]),
            ),
          );
        },
      );
}
