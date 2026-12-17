import 'package:flutter/foundation.dart';

/// Ghi lỗi có ngữ cảnh thay cho các khối `catch (_) {}` rỗng.
void logError(String where, Object error, [StackTrace? stack]) {
  debugPrint('[ERROR] $where: $error');
  if (kDebugMode && stack != null) debugPrint('$stack');
}
