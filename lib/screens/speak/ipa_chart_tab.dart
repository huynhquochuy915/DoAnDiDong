import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/feedback.dart';
import '../../data/ipa_data.dart';

class IpaChartTab extends StatefulWidget {
  final ValueChanged<int>? onEarnXp;

  const IpaChartTab({super.key, this.onEarnXp});

  @override
  State<IpaChartTab> createState() => _IpaChartTabState();
}

class _IpaChartTabState extends State<IpaChartTab> {
  static const Color kInk = Color(0xFF1B1740);
  static const Color kCream = Color(0xFFFFF6E3);
  static const Color kPaper = Color(0xFFFFFDF7);
  static const Color kSoft = Color(0xFF5F5C85);
  static const Color kSuccess = Color(0xFF2EC4A0);
  static const Color kWarning = Color(0xFFFFC83D);
  static const Color kSky = Color(0xFF4CC3FF);

  final FlutterTts _tts = FlutterTts();
  String? _playingId;
  IpaSound? _selectedSound;
  Map<String, int> _practiceCounts = {};

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadProgress();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    _tts.setCompletionHandler(() {
      if (mounted) {
        setState(() => _playingId = null);
      }
    });
    _tts.setCancelHandler(() {
      if (mounted) {
        setState(() => _playingId = null);
      }
    });
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, int>{};
    for (final s in [...kVowelsList, ...kConsonantsList]) {
      final count = prefs.getInt('ipa_count_${s.id}') ?? 0;
      if (count > 0) map[s.id] = count;
    }
    if (mounted) {
      setState(() => _practiceCounts = map);
    }
  }

  Future<void> _playSound(IpaSound sound, {bool slow = false}) async {
    HapticFeedback.lightImpact();
    setState(() {
      _playingId = sound.id;
      _selectedSound = sound;
    });

    await _tts.stop();
    await _tts.setSpeechRate(slow ? 0.28 : 0.44);
    await _tts.speak(sound.exampleWord);

    final nextCount = ((_practiceCounts[sound.id] ?? 0) + 1).clamp(0, 5);
    setState(() {
      _practiceCounts[sound.id] = nextCount;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ipa_count_${sound.id}', nextCount);
  }

  void _openQuickPractice() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _IpaPracticeSheet(
        tts: _tts,
        onComplete: (earnedXp) {
          widget.onEarnXp?.call(earnedXp);
        },
      ),
    );
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        // Top Hero Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: kPaper,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: kInk, width: 2.5),
            boxShadow: const [BoxShadow(color: kInk, offset: Offset(4, 4))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cùng học phát âm tiếng Anh!',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: kInk,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tập nghe và luyện phát âm chuẩn bảng IPA. Nhấn từng ô để nghe, nhấn giữ để nghe tốc độ chậm.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kSoft,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              _PopActionButton(
                label: 'Bắt đầu luyện tập +10 XP',
                backgroundColor: kSky,
                textColor: kInk,
                icon: Icons.volume_up_rounded,
                onTap: _openQuickPractice,
              ),
            ],
          ),
        ),

        // Selected IPA pronunciation tip bar
        if (_selectedSound != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: kWarning,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kInk, width: 2),
              boxShadow: const [BoxShadow(color: kInk, offset: Offset(3, 3))],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: kPaper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: kInk, width: 2),
                  ),
                  child: Text(
                    _selectedSound!.symbol,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: kInk,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_selectedSound!.exampleWord} ${_selectedSound!.exampleIpa}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: kInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _selectedSound!.tip,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: kInk,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _playSound(_selectedSound!, slow: true),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: kPaper,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kInk, width: 2),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.slow_motion_video_rounded,
                          size: 16,
                          color: kInk,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Chậm',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: kInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Section 1: Vowels
        const SizedBox(height: 20),
        const _SectionHeader(title: 'Nguyên âm', subtitle: '15 âm IPA'),
        const SizedBox(height: 10),
        _buildIpaGrid(kVowelsList),

        // Section 2: Consonants
        const SizedBox(height: 22),
        const _SectionHeader(title: 'Phụ âm', subtitle: '24 âm IPA'),
        const SizedBox(height: 10),
        _buildIpaGrid(kConsonantsList),
      ],
    );
  }

  Widget _buildIpaGrid(List<IpaSound> sounds) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sounds.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.08,
      ),
      itemBuilder: (context, index) {
        final sound = sounds[index];
        final isPlaying = _playingId == sound.id;
        final isSelected = _selectedSound?.id == sound.id;
        final count = _practiceCounts[sound.id] ?? 0;
        final progress = (count / 5.0).clamp(0.0, 1.0);

        return GestureDetector(
          onTap: () => _playSound(sound),
          onLongPress: () => _playSound(sound, slow: true),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            transform: isPlaying
                ? Matrix4.translationValues(2, 2, 0)
                : Matrix4.identity(),
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
            decoration: BoxDecoration(
              color: isPlaying
                  ? kSky
                  : isSelected
                      ? const Color(0xFFEAF7FF)
                      : kPaper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kInk, width: 2.2),
              boxShadow: isPlaying
                  ? const []
                  : const [BoxShadow(color: kInk, offset: Offset(3, 3))],
            ),
            child: Stack(
              children: [
                if (isPlaying)
                  const Positioned(
                    top: 0,
                    right: 0,
                    child: Icon(Icons.volume_up_rounded, size: 15, color: kInk),
                  ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(height: 2),
                    Text(
                      sound.symbol,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: kInk,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      sound.exampleWord,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isPlaying ? kInk : kSoft,
                      ),
                    ),
                    Container(
                      height: 6,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: kCream,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: kInk, width: 1.4),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress,
                        child: Container(
                          decoration: BoxDecoration(
                            color: progress >= 1.0 ? kSuccess : kWarning,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1B1740),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFDF7),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: const Color(0xFF1B1740), width: 1.8),
          ),
          child: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF5F5C85),
            ),
          ),
        ),
      ],
    );
  }
}

class _PopActionButton extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;
  final VoidCallback? onTap;

  const _PopActionButton({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: enabled ? backgroundColor : const Color(0xFFE9DFC8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: enabled ? const Color(0xFF1B1740) : const Color(0xFF9E99B8),
            width: 2.5,
          ),
          boxShadow: enabled
              ? const [
                  BoxShadow(color: Color(0xFF1B1740), offset: Offset(4, 4)),
                ]
              : const [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 20,
                color: enabled ? textColor : const Color(0xFF5F5C85),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.3,
                color: enabled ? textColor : const Color(0xFF5F5C85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ---------- 8-Question IPA Listening Practice (+10 XP) ---------- */

class _IpaPracticeSheet extends StatefulWidget {
  final FlutterTts tts;
  final ValueChanged<int> onComplete;

  const _IpaPracticeSheet({required this.tts, required this.onComplete});

  @override
  State<_IpaPracticeSheet> createState() => _IpaPracticeSheetState();
}

class _IpaPracticeSheetState extends State<_IpaPracticeSheet> {
  static const Color kInk = Color(0xFF1B1740);
  static const Color kCream = Color(0xFFFFF6E3);
  static const Color kPaper = Color(0xFFFFFDF7);
  static const Color kPrimary = Color(0xFF6847EE);
  static const Color kSuccess = Color(0xFF2EC4A0);
  static const Color kError = Color(0xFFFF6B5E);
  static const Color kSky = Color(0xFF4CC3FF);
  static const Color kWarning = Color(0xFFFFC83D);

  int _index = 0;
  String? _selected;
  bool _checked = false;
  int _correctCount = 0;

  @override
  void initState() {
    super.initState();
    _speakCurrent();
  }

  Future<void> _speakCurrent() async {
    final item = kIpaQuickQuiz[_index];
    await widget.tts.stop();
    await widget.tts.setSpeechRate(0.42);
    await widget.tts.speak(item.spokenWord);
  }

  void _checkAnswer() {
    if (_selected == null || _checked) return;
    final item = kIpaQuickQuiz[_index];
    final isRight = _selected!.startsWith('${item.targetSymbol} ');
    if (isRight) {
      Fx.right();
    } else {
      Fx.wrong();
    }
    setState(() {
      _checked = true;
      if (isRight) _correctCount++;
    });
  }

  void _next() {
    if (_index + 1 >= kIpaQuickQuiz.length) {
      final earned = _correctCount >= 6 ? 10 : 5;
      widget.onComplete(earned);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: kInk,
          content: Text(
            'Hoàn thành luyện IPA ($_correctCount/${kIpaQuickQuiz.length}) · +$earned XP!',
            style: const TextStyle(fontWeight: FontWeight.w800, color: kCream),
          ),
        ),
      );
      return;
    }
    setState(() {
      _index++;
      _selected = null;
      _checked = false;
    });
    _speakCurrent();
  }

  @override
  Widget build(BuildContext context) {
    final item = kIpaQuickQuiz[_index];
    final isRight =
        _selected != null && _selected!.startsWith('${item.targetSymbol} ');
    final progress = (_index + (_checked ? 1 : 0)) / kIpaQuickQuiz.length;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: kCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: kInk, width: 3),
          left: BorderSide(color: kInk, width: 3),
          right: BorderSide(color: kInk, width: 3),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: kInk, size: 26),
              ),
              Expanded(
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: kPaper,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: kInk, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: progress.clamp(0.0, 1.0),
                        child: Container(color: kSuccess),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${_index + 1}/${kIpaQuickQuiz.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: kInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'LUYỆN IPA · CÂU ${_index + 1} / ${kIpaQuickQuiz.length}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
              color: kPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Chọn âm bạn vừa nghe được',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _speakCurrent,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: kSky,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: kInk, width: 2.5),
                boxShadow: const [BoxShadow(color: kInk, offset: Offset(4, 4))],
              ),
              child: const Icon(Icons.volume_up_rounded, size: 42, color: kInk),
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.6,
            children: item.options.map((opt) {
              final selected = _selected == opt;
              Color bg = kPaper;
              Color fg = kInk;
              if (_checked && opt.startsWith('${item.targetSymbol} ')) {
                bg = kSuccess;
              } else if (_checked && selected && !isRight) {
                bg = kError;
              } else if (selected) {
                bg = kPrimary;
                fg = Colors.white;
              }

              return GestureDetector(
                onTap: _checked ? null : () => setState(() => _selected = opt),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kInk, width: 2.2),
                    boxShadow: const [
                      BoxShadow(color: kInk, offset: Offset(3, 3)),
                    ],
                  ),
                  child: Text(
                    opt,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: fg,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          if (!_checked)
            _PopActionButton(
              label: 'Kiểm tra',
              backgroundColor: kPrimary,
              textColor: Colors.white,
              onTap: _selected == null ? null : _checkAnswer,
            )
          else
            _PopActionButton(
              label: _index + 1 >= kIpaQuickQuiz.length
                  ? 'Nhận XP'
                  : 'Tiếp tục',
              backgroundColor: isRight ? kSuccess : kWarning,
              textColor: kInk,
              onTap: _next,
            ),
        ],
      ),
    );
  }
}
