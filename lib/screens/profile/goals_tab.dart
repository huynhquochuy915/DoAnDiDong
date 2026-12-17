import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme.dart';
import '../../firebase/firebase_service.dart';
import '../../models/app_state.dart';
import '../../widgets/pip.dart';
import '../../core/logger.dart';

class _DailyQuestItem {
  final String id;
  final String title;
  final int current;
  final int target;
  final int rewardXp;
  final int rewardHearts;

  const _DailyQuestItem({
    required this.id,
    required this.title,
    required this.current,
    required this.target,
    required this.rewardXp,
    this.rewardHearts = 0,
  });

  bool get isCompleted => current >= target;
}

class GoalsTab extends StatefulWidget {
  final AppState s;
  final void Function(int bonusXp, int bonusHearts)? onClaimChest;

  const GoalsTab({
    super.key,
    required this.s,
    this.onClaimChest,
  });

  @override
  State<GoalsTab> createState() => _GoalsTabState();
}

class _GoalsTabState extends State<GoalsTab> {
  Set<String> _claimedToday = {};
  int _localBonusXp = 0;
  late Timer _clockTimer;
  String _timeRemainingLabel = '';
  List<LeaderboardEntry> _leaderboard = const [];
  bool _loadingBoard = true;
  String? _boardError;

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  int get _lessonsDone {
    try {
      final val = (widget.s as dynamic).done;
      if (val is int) return val;
    } catch (e, st) {
      logError('goals_tab._lessonsDone', e, st);
    }
    return widget.s.xp > 0 ? 1 : 0;
  }

  int get _reviewedCardsCount {
    try {
      return widget.s.cards.where((c) => c.box > 0).length;
    } catch (_) {
      return 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _updateCountdown();
    _clockTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _updateCountdown(),
    );
    _loadClaimed();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    if (mounted) {
      setState(() {
        _loadingBoard = true;
        _boardError = null;
      });
    }
    try {
      final list = await FirebaseService.instance
          .fetchLeaderboard(widget.s)
          .timeout(const Duration(seconds: 8));
      if (!mounted) return;
      setState(() {
        _leaderboard = list;
        _loadingBoard = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingBoard = false;
        _boardError = 'Chưa thể tải bảng xếp hạng lúc này (kiểm tra kết nối mạng).';
      });
    }
  }

  void _updateCountdown() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final diff = midnight.difference(now);
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    if (mounted) {
      setState(() {
        _timeRemainingLabel = hours > 0 ? 'CÒN ${hours}G ${mins}P' : 'CÒN $mins PHÚT';
      });
    }
  }

  Future<void> _loadClaimed() async {
    final prefs = await SharedPreferences.getInstance();
    final saved =
        prefs.getStringList('claimed_quests_${widget.s.userId}_$_todayKey') ??
            [];
    if (mounted) {
      setState(() => _claimedToday = saved.toSet());
    }
  }

  Future<void> _claimQuest(_DailyQuestItem quest) async {
    if (!quest.isCompleted || _claimedToday.contains(quest.id)) return;
    HapticFeedback.mediumImpact();

    final updated = {..._claimedToday, quest.id};
    setState(() {
      _claimedToday = updated;
      _localBonusXp += quest.rewardXp;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'claimed_quests_${widget.s.userId}_$_todayKey',
      updated.toList(),
    );

    widget.onClaimChest?.call(quest.rewardXp, quest.rewardHearts);

    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: C.warning,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: C.ink, width: 3),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Pip(size: 86, mood: 'cheer'),
            const SizedBox(height: 10),
            Text(
              'MỞ RƯƠNG THÀNH CÔNG!',
              textAlign: TextAlign.center,
              style: ts(18, w: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              quest.rewardHearts > 0
                  ? 'Bạn nhận được +${quest.rewardXp} XP và +${quest.rewardHearts} Tim!'
                  : 'Bạn nhận được phần thưởng +${quest.rewardXp} XP!',
              textAlign: TextAlign.center,
              style: ts(13, w: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: C.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: C.ink, width: 2.2),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Tuyệt vời!',
                  style: ts(14, w: FontWeight.w900, c: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final lessonsDone = _lessonsDone;
    final totalXp = s.xp + (widget.onClaimChest == null ? _localBonusXp : 0);
    final reviewedCount = _reviewedCardsCount;

    final dailyQuests = [
      _DailyQuestItem(
        id: 'q_lesson_1',
        title: 'Hoàn thành 1 bài học',
        current: lessonsDone.clamp(0, 1),
        target: 1,
        rewardXp: 15,
      ),
      _DailyQuestItem(
        id: 'q_xp_30',
        title: 'Kiếm 30 XP hôm nay',
        current: totalXp.clamp(0, 30),
        target: 30,
        rewardXp: 20,
        rewardHearts: 1,
      ),
      _DailyQuestItem(
        id: 'q_vocab_3',
        title: 'Ôn tập 3 thẻ từ vựng',
        current: reviewedCount.clamp(0, 3),
        target: 3,
        rewardXp: 15,
      ),
    ];

    final badges = [
      _BadgeData(
        title: 'Bước đầu tiên',
        subtitle: 'Hoàn thành bài học đầu tiên',
        unlocked: lessonsDone >= 1,
        icon: Icons.flag_rounded,
      ),
      _BadgeData(
        title: 'Học nhanh',
        subtitle: 'Vượt qua bài thi học vượt',
        unlocked: lessonsDone >= 4,
        icon: Icons.fast_forward_rounded,
      ),
      _BadgeData(
        title: 'Bậc thầy Phần 1',
        subtitle: 'Hoàn thành tất cả bài Phần 1',
        unlocked: lessonsDone >= 8,
        icon: Icons.emoji_events_rounded,
      ),
      _BadgeData(
        title: 'Thợ săn XP',
        subtitle: 'Đạt tổng cộng 50 XP',
        unlocked: totalXp >= 50,
        icon: Icons.bolt_rounded,
      ),
      _BadgeData(
        title: 'Sưu tầm từ vựng',
        subtitle: 'Ôn tập 5 thẻ Flashcard',
        unlocked: reviewedCount >= 5,
        icon: Icons.style_rounded,
      ),
      _BadgeData(
        title: 'Khởi động chuỗi',
        subtitle: 'Đạt chuỗi học 3 ngày liên tiếp',
        unlocked: s.streak >= 3,
        icon: Icons.local_fire_department_rounded,
      ),
    ];

    final unlockedBadgesCount = badges.where((b) => b.unlocked).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Purple Hero Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: pop(C.primary, radius: 22),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nhiệm vụ',
                        style: ts(23, w: FontWeight.w900, c: Colors.white),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Hoàn thành nhiệm vụ để nhận thưởng!',
                        style: ts(13.5, w: FontWeight.w700, c: Colors.white, h: 1.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Stack(
                  alignment: Alignment.bottomLeft,
                  children: [
                    const Pip(size: 74, mood: 'cheer'),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: pop(C.sky, radius: 10, shadow: 0, border: 2),
                      child: const Icon(
                        Icons.inventory_2_rounded,
                        size: 16,
                        color: C.ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. DAILY QUESTS + Countdown + Progress + Chest
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: pop(C.paper, radius: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'NHIỆM VỤ HẰNG NGÀY',
                      style: ts(12, w: FontWeight.w900, c: C.soft),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_filled_rounded,
                          size: 15,
                          color: Color(0xFFD97706),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _timeRemainingLabel,
                          style: ts(12, w: FontWeight.w900, c: const Color(0xFFD97706)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...dailyQuests.map((quest) {
                  final claimed = _claimedToday.contains(quest.id);
                  final ratio = (quest.current / quest.target).clamp(0.0, 1.0);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                quest.title,
                                style: ts(15, w: FontWeight.w900),
                              ),
                              const SizedBox(height: 8),
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    height: 20,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: C.cream,
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(color: C.ink, width: 2),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(99),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: FractionallySizedBox(
                                          widthFactor: ratio,
                                          child: Container(color: C.success),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${quest.current} / ${quest.target}',
                                    style: ts(11, w: FontWeight.w900),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: quest.isCompleted && !claimed
                              ? () => _claimQuest(quest)
                              : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 54,
                            height: 54,
                            decoration: pop(
                              claimed
                                  ? C.success
                                  : quest.isCompleted
                                      ? C.warning
                                      : C.locked,
                              radius: 16,
                              shadow: quest.isCompleted && !claimed ? 3 : 0,
                              border: 2.2,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  claimed
                                      ? Icons.check_circle_rounded
                                      : Icons.inventory_2_rounded,
                                  size: 22,
                                  color: claimed || quest.isCompleted
                                      ? C.ink
                                      : C.soft,
                                ),
                                Text(
                                  claimed ? 'Đã nhận' : '+${quest.rewardXp}XP',
                                  style: ts(
                                    9.5,
                                    w: FontWeight.w900,
                                    c: claimed || quest.isCompleted
                                        ? C.ink
                                        : C.soft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          // 3. UPCOMING QUESTS
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: pop(C.paper, radius: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NHIỆM VỤ SẮP TỚI',
                  style: ts(12, w: FontWeight.w900, c: C.soft),
                ),
                const SizedBox(height: 12),
                _buildUpcomingLockedRow(daysLeft: 3),
                const SizedBox(height: 12),
                _buildUpcomingLockedRow(daysLeft: 3),
              ],
            ),
          ),

          // 4. BADGES
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: pop(C.paper, radius: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Huy hiệu', style: ts(18, w: FontWeight.w900)),
                    Text(
                      '$unlockedBadgesCount/${badges.length}',
                      style: ts(13, w: FontWeight.w900, c: C.soft),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: badges.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.55,
                  ),
                  itemBuilder: (_, idx) {
                    final b = badges[idx];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: pop(
                        b.unlocked ? C.success : C.locked,
                        radius: 16,
                        shadow: 2,
                        border: 2,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            b.unlocked ? b.icon : Icons.lock_rounded,
                            size: 20,
                            color: b.unlocked ? C.ink : C.soft,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            b.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(13.5,
                                w: FontWeight.w900,
                                c: b.unlocked ? C.ink : C.soft),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            b.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(10.5,
                                w: FontWeight.w700,
                                c: b.unlocked ? C.ink : C.soft),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // 5. Bảng xếp hạng tuần (Cloud Realtime từ Firestore)
          const SizedBox(height: 16),
          _buildWeeklyLeaderboardCard(),
        ],
      ),
    );
  }

  Widget _buildWeeklyLeaderboardCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: pop(C.paper, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events_rounded, size: 20, color: Color(0xFFD97706)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'BẢNG XẾP HẠNG TUẦN',
                  style: ts(12, w: FontWeight.w900, c: C.soft),
                ),
              ),
              IconButton(
                tooltip: 'Làm mới bảng xếp hạng',
                visualDensity: VisualDensity.compact,
                onPressed: _loadingBoard ? null : _loadLeaderboard,
                icon: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loadingBoard)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_boardError != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: C.cream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.ink, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.wifi_off_rounded, size: 18, color: C.soft),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_boardError!,
                        style: ts(12.5, w: FontWeight.w600, c: C.soft)),
                  ),
                ],
              ),
            )
          else if (_leaderboard.isEmpty)
            Text(
              'Chưa có dữ liệu xếp hạng. Hoàn thành bài học đầu tiên để ghi danh!',
              style: ts(13, w: FontWeight.w600, c: C.soft),
            )
          else
            Column(
              children: [
                for (var idx = 0; idx < _leaderboard.take(10).length; idx++)
                  _buildLeaderboardRow(idx + 1, _leaderboard[idx]),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardRow(int rank, LeaderboardEntry e) {
    final bg = e.isCurrentUser ? C.warning : C.cream;
    final rankColor = rank == 1
        ? const Color(0xFFF59E0B)
        : rank == 2
            ? const Color(0xFF94A3B8)
            : rank == 3
                ? const Color(0xFFB45309)
                : C.paper;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pop(bg, radius: 14, shadow: e.isCurrentUser ? 2 : 0, border: 1.8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: rankColor,
              shape: BoxShape.circle,
              border: Border.all(color: C.ink, width: 1.6),
            ),
            child: Text(
              '$rank',
              style: ts(12,
                  w: FontWeight.w900,
                  c: rank <= 3 ? Colors.white : C.ink),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.isCurrentUser ? '${e.name} (Bạn)' : e.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(14, w: FontWeight.w800),
                ),
                Text(
                  '🔥 ${e.streak} ngày · 📖 ${e.done} bài · Cấp ${e.level}',
                  style: ts(11, w: FontWeight.w600, c: C.soft),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: pop(C.paper, radius: 99, shadow: 0, border: 1.5),
            child: Text(
              '⚡ ${e.xp} XP',
              style: ts(12, w: FontWeight.w900, c: C.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingLockedRow({required int daysLeft}) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bật mí sau $daysLeft ngày',
                style: ts(14.5, w: FontWeight.w800, c: C.soft),
              ),
              const SizedBox(height: 8),
              Container(
                height: 16,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: C.locked,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: C.ink.withValues(alpha: 0.45), width: 1.8),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: C.locked,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: C.ink.withValues(alpha: 0.5), width: 2),
          ),
          child: const Icon(
            Icons.lock_outline_rounded,
            size: 22,
            color: C.soft,
          ),
        ),
      ],
    );
  }
}

class _BadgeData {
  final String title;
  final String subtitle;
  final bool unlocked;
  final IconData icon;

  const _BadgeData({
    required this.title,
    required this.subtitle,
    required this.unlocked,
    required this.icon,
  });
}
