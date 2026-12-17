import 'package:flutter/material.dart';
import '../../widgets/segmented.dart';
import 'conversation_tab.dart';
import 'offline_view.dart';
import 'pronounce_tab.dart';

class SpeakScreen extends StatefulWidget {
  final int userId;
  final bool offline;
  final VoidCallback onRetry;
  final ValueChanged<int>? onEarnXp;

  const SpeakScreen({
    super.key,
    required this.userId,
    required this.offline,
    required this.onRetry,
    this.onEarnXp,
  });

  @override
  State<SpeakScreen> createState() => _SpeakState();
}

class _SpeakState extends State<SpeakScreen> {
  String mode = 'pronounce';

  @override
  Widget build(BuildContext context) {
    if (widget.offline) return OfflineView(onRetry: widget.onRetry);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Segmented<String>(
          value: mode,
          options: const {
            'pronounce': 'Luyện phát âm',
            'chat': 'Hội thoại AI',
          },
          onChanged: (v) => setState(() => mode = v),
        ),
      ),
      Expanded(
        child: mode == 'pronounce'
            ? PronounceTab(userId: widget.userId)
            : ConversationTab(userId: widget.userId),
      ),
    ]);
  }
}