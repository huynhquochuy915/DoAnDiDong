import 'dart:math';

import '../models/app_state.dart';
import '../models/vocab_card.dart';

/// Hợp nhất sổ từ vựng theo từng thẻ (theo id), không lấy nguyên khối một phía:
/// - thẻ chỉ có ở một phía thì được giữ lại;
/// - thẻ có ở cả hai phía: bản có `updatedAtMs` mới hơn thắng; nếu bằng nhau
///   (hoặc dữ liệu cũ chưa có dấu thời gian) thì lấy bản có độ nhớ (box) cao hơn.
/// Lưu ý: chưa có "dấu xóa" nên thẻ đã xóa ở một máy có thể xuất hiện lại từ máy kia.
List<VocabCard> mergeCards(List<VocabCard> local, List<VocabCard> cloud) {
  final byId = <int, VocabCard>{for (final c in local) c.id: c};
  for (final c in cloud) {
    final l = byId[c.id];
    if (l == null) {
      byId[c.id] = c;
      continue;
    }
    if (c.updatedAtMs != l.updatedAtMs) {
      if (c.updatedAtMs > l.updatedAtMs) byId[c.id] = c;
    } else if (c.box > l.box) {
      byId[c.id] = c;
    }
  }
  return byId.values.toList()..sort((a, b) => a.id.compareTo(b.id));
}

/// Hợp nhất hồ sơ: các bộ đếm chỉ tăng (XP, số bài) lấy giá trị lớn hơn;
/// chuỗi ngày học theo phía có ngày học gần nhất; sổ từ vựng hợp nhất theo từng thẻ.
/// Sửa trực tiếp [local] rồi trả về chính nó.
AppState mergeProgress(AppState local, AppState cloud) {
  final cloudNewer = cloud.lastStudy.compareTo(local.lastStudy) > 0;
  local.xp = max(local.xp, cloud.xp);
  // Tiến độ tính riêng từng mục tiêu: không để số bài của lộ trình này đè sang lộ trình khác
  final goals = {
    local.prefs.goal,
    cloud.prefs.goal,
    ...local.doneByGoal.keys,
    ...cloud.doneByGoal.keys,
  };
  for (final g in goals) {
    final best = max(local.progressFor(g), cloud.progressFor(g));
    if (g == local.prefs.goal) {
      local.done = best;
    } else {
      local.doneByGoal[g] = best;
    }
  }
  local.lessonsDone = max(local.lessonsDone, cloud.lessonsDone);
  local.perfectLessons = max(local.perfectLessons, cloud.perfectLessons);
  if (cloudNewer) {
    local.streak = cloud.streak;
    local.lastStudy = cloud.lastStudy;
  }
  local.cards = mergeCards(local.cards, cloud.cards);
  return local;
}
