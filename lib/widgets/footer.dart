import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';

class FooterTabItem {
  final String id;
  final String label;
  final IconData icon;
  final Color badgeBg;
  final Color iconColor;

  const FooterTabItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.badgeBg,
    required this.iconColor,
  });
}

/// Thanh điều hướng dưới cùng tách 5 mục riêng kiểu Duolingo (Tiếng Việt)
/// Các id tương ứng: 'learn' | 'ipa' | 'speak' | 'quests' | 'me'
class DuolingoFooter extends StatelessWidget {
  final String currentTab;
  final ValueChanged<String> onSelect;

  const DuolingoFooter({
    super.key,
    required this.currentTab,
    required this.onSelect,
  });

  static const List<FooterTabItem> items = [
    FooterTabItem(
      id: 'learn',
      label: 'Học',
      icon: Icons.home_rounded,
      badgeBg: C.warning,
      iconColor: C.coral,
    ),
    FooterTabItem(
      id: 'ipa',
      label: 'Phát âm',
      icon: Icons.record_voice_over_rounded,
      badgeBg: Color(0xFFFFD6CE),
      iconColor: C.coral,
    ),
    FooterTabItem(
      id: 'speak',
      label: 'Luyện nói',
      icon: Icons.mic_rounded,
      badgeBg: C.bubble,
      iconColor: C.ink,
    ),
    FooterTabItem(
      id: 'quests',
      label: 'Nhiệm vụ',
      icon: Icons.inventory_2_rounded,
      badgeBg: Color(0xFFFFE082),
      iconColor: Color(0xFFB45309),
    ),
    FooterTabItem(
      id: 'me',
      label: 'Hồ sơ',
      icon: Icons.person_rounded,
      badgeBg: Color(0xFFD8CCFF),
      iconColor: C.primary,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: C.paper,
        border: Border(top: BorderSide(color: C.ink, width: 2.5)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: items.map((item) {
              final active = currentTab == item.id;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: active,
                  label: item.label,
                  excludeSemantics: true,
                  child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (!active) {
                      HapticFeedback.selectionClick();
                      onSelect(item.id);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      color: active
                          ? C.sky.withValues(alpha: 0.22)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: active ? C.sky : Colors.transparent,
                        width: 2.2,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: item.badgeBg,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: C.ink, width: 1.8),
                            boxShadow: active
                                ? const [
                                    BoxShadow(
                                      color: C.ink,
                                      offset: Offset(1.5, 1.5),
                                    ),
                                  ]
                                : const [],
                          ),
                          child: Icon(
                            item.icon,
                            size: 20,
                            color: item.iconColor,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(
                            10.5,
                            w: active ? FontWeight.w900 : FontWeight.w700,
                            c: active ? C.ink : C.soft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
