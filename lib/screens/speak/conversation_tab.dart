import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/feedback.dart';
import '../../core/speech_service.dart';
import '../../core/theme.dart';
import '../../core/tts.dart';
import '../../database/database_helper.dart';
import '../../firebase/firebase_service.dart';
import '../../services/ai_chat_service.dart';
import '../../widgets/pip.dart';
import '../../widgets/pop_btn.dart';

/* ---------- Hội thoại thông minh với AI API thực tế (Pollinations / Gemini / Groq) ---------- */

class _ChatMessage {
  final bool isAi;
  final String text;
  final String translation;
  String correction = '';
  final String providerLabel;
  final int? score;
  bool showTranslation = false;

  _ChatMessage({
    required this.isAi,
    required this.text,
    this.translation = '',
    this.providerLabel = '',
    this.score,
  });
}

class ConversationTab extends StatefulWidget {
  final int userId; // lưu kết quả vào bảng LichSuLuyenNoi & tự động đồng bộ Firebase
  const ConversationTab({super.key, required this.userId});

  @override
  State<ConversationTab> createState() => _ConversationState();
}

class _ConversationState extends State<ConversationTab> {
  final _sc = ScrollController();
  final _inputC = TextEditingController();
  final _speech = SpeechService.instance;
  final _ai = AiChatService.instance;

  AiScenario _scenario = kAiScenarios.first;
  late List<_ChatMessage> _msgs;
  late List<String> _suggestions;

  bool _listening = false;
  bool _thinking = false;
  bool _showSuggestions = true;
  String _liveTranscript = '';
  String _statusNote = '';
  int _turnsCount = 0;

  @override
  void initState() {
    super.initState();
    _ai.loadConfig();
    _initScenario(_scenario, notify: false);
  }

  @override
  void dispose() {
    _speech.onStatus = null;
    _speech.cancel();
    _sc.dispose();
    _inputC.dispose();
    super.dispose();
  }

  void _initScenario(AiScenario sc, {bool notify = true}) {
    _scenario = sc;
    _msgs = [
      _ChatMessage(
        isAi: true,
        text: sc.openingEn,
        translation: sc.openingVi,
        providerLabel: 'Gia sư AI Pip',
      ),
    ];
    _suggestions = List<String>.from(sc.starterHints);
    _listening = false;
    _thinking = false;
    _liveTranscript = '';
    _statusNote = '';
    _turnsCount = 0;
    if (notify && mounted) setState(() {});
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_sc.hasClients) {
        _sc.animateTo(
          _sc.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Gửi tin nhắn người học (từ bàn phím, gợi ý hoặc micro) tới AI Chat API.
  Future<void> _sendText(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _thinking) return;

    FocusScope.of(context).unfocus();
    _inputC.clear();

    final history = <AiChatTurn>[
      for (final m in _msgs)
        AiChatTurn(role: m.isAi ? 'assistant' : 'user', content: m.text),
    ];

    final userMsg = _ChatMessage(isAi: false, text: text);
    setState(() {
      _listening = false;
      _liveTranscript = '';
      _statusNote = '';
      _thinking = true;
      _msgs.add(userMsg);
    });
    _scrollToBottom();

    final reply = await _ai.sendMessage(
      scenario: _scenario,
      history: history,
      userMessage: text,
    );

    if (!mounted) return;

    final passed = reply.score >= kPassPercent;
    if (passed) {
      Fx.right();
    }

    setState(() {
      _thinking = false;
      _turnsCount++;
      if (reply.correction.isNotEmpty) {
        userMsg.correction = reply.correction;
      }
      _msgs.add(
        _ChatMessage(
          isAi: true,
          text: reply.reply,
          translation: reply.translation,
          providerLabel: reply.providerLabel,
          score: reply.score,
        ),
      );
      _suggestions = reply.suggestions;
      if (reply.isOfflineFallback) {
        _statusNote = reply.fallbackHint ??
            'Đang mất kết nối mạng — Pip tạm trả lời bằng Trợ lý ngoại tuyến.';
      }
    });
    _scrollToBottom();

    if (_ai.config.value.autoSpeak) {
      speak(reply.reply);
    }

    // Lưu lượt luyện nói vào SQLite (bảng LichSuLuyenNoi)
    DatabaseHelper.instance.addSpeaking(
      userId: widget.userId,
      kind: 'conversation',
      target: _scenario.title,
      heard: text,
      score: reply.score,
      passed: passed,
      demo: reply.isOfflineFallback,
    );

    // Tự động lưu lịch sử hội thoại AI lên Cloud Firestore
    FirebaseService.instance.syncAiConversationTurn(
      userId: widget.userId,
      scenarioId: _scenario.id,
      userText: text,
      aiReply: reply.reply,
      correction: reply.correction,
      score: reply.score,
      provider: reply.providerLabel,
    );
  }

  void _finishVoice() {
    if (!mounted || !_listening) return;
    final said = _liveTranscript.trim();
    if (said.isEmpty) {
      setState(() {
        _listening = false;
        _statusNote =
            'Không nghe rõ giọng nói. Hãy nhấn lại micro hoặc gõ tiếng Anh bên dưới.';
      });
      return;
    }
    _sendText(said);
  }

  Future<void> _toggleMic() async {
    if (_thinking) return;
    if (_listening) {
      await _speech.stop();
      _finishVoice();
      return;
    }

    setState(() {
      _listening = true;
      _liveTranscript = '';
      _statusNote = '';
    });

    final ok = await _speech.init();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _listening = false;
        _statusNote =
            'Thiết bị này chưa hỗ trợ thu âm giọng nói. Bạn hãy gõ tiếng Anh hoặc nhấn vào câu gợi ý bên dưới!';
      });
      return;
    }

    _speech.onStatus = (s) {
      if (s == 'done' || s == 'notListening') _finishVoice();
    };

    try {
      await _speech.listen((words, isFinal) {
        if (!mounted) return;
        setState(() => _liveTranscript = words);
        if (isFinal) _finishVoice();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _statusNote =
            'Không thể khởi động micro. Bạn có thể gõ tiếng Anh trực tiếp bên dưới.';
      });
    }
  }

  Future<void> _openAiSettings() async {
    final current = _ai.config.value;
    var selectedProvider = current.provider;
    var autoSpeak = current.autoSpeak;
    final geminiC = TextEditingController(text: current.geminiApiKey);
    final groqC = TextEditingController(text: current.groqApiKey);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
                decoration: const BoxDecoration(
                  color: C.cream,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border(
                    top: BorderSide(color: C.ink, width: 2.5),
                    left: BorderSide(color: C.ink, width: 2.5),
                    right: BorderSide(color: C.ink, width: 2.5),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: pop(C.sky,
                                radius: 12, shadow: 2, border: 2),
                            child: const Icon(Icons.auto_awesome, color: C.ink),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Cài đặt AI Chat',
                                    style: ts(18, w: FontWeight.w800)),
                                Text('Chọn nhà cung cấp AI & tùy chọn giọng đọc',
                                    style: ts(12, w: FontWeight.w500, c: C.soft)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('NHÀ CUNG CẤP AI',
                          style: ts(11, w: FontWeight.w800, c: C.soft)),
                      const SizedBox(height: 6),
                      for (final p in AiProvider.values)
                        GestureDetector(
                          onTap: () => setModalState(() => selectedProvider = p),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: pop(
                              selectedProvider == p ? C.warning : C.paper,
                              radius: 14,
                              shadow: 2,
                              border: 2,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  selectedProvider == p
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(p.label,
                                          style: ts(14, w: FontWeight.w800)),
                                      Text(
                                        p == AiProvider.pollinationsFree
                                            ? 'API miễn phí tích hợp sẵn · Chạy ngay không cần khóa API'
                                            : p == AiProvider.gemini
                                                ? 'Google AI Studio · Sửa ngữ pháp nhanh & chính xác'
                                                : 'Groq Cloud · Phản hồi GPT-OSS 120B siêu tốc',
                                        style: ts(11,
                                            w: FontWeight.w500, c: C.soft),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (selectedProvider == AiProvider.gemini) ...[
                        const SizedBox(height: 4),
                        Text('KHÓA API GEMINI (AI STUDIO)',
                            style: ts(11, w: FontWeight.w800, c: C.soft)),
                        const SizedBox(height: 4),
                        Container(
                          decoration: pop(Colors.white,
                              radius: 12, shadow: 2, border: 2),
                          child: TextField(
                            controller: geminiC,
                            obscureText: true,
                            style: ts(14, w: FontWeight.w500),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'AIzaSy... (bỏ trống sẽ dùng AI miễn phí)',
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                      ],
                      if (selectedProvider == AiProvider.groq) ...[
                        const SizedBox(height: 4),
                        Text('KHÓA API GROQ',
                            style: ts(11, w: FontWeight.w800, c: C.soft)),
                        const SizedBox(height: 4),
                        Container(
                          decoration: pop(Colors.white,
                              radius: 12, shadow: 2, border: 2),
                          child: TextField(
                            controller: groqC,
                            obscureText: true,
                            style: ts(14, w: FontWeight.w500),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'gsk_... (bỏ trống sẽ dùng AI miễn phí)',
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration:
                            pop(C.paper, radius: 14, shadow: 2, border: 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Tự động đọc phản hồi của Pip',
                                      style: ts(14, w: FontWeight.w800)),
                                  Text('Phát âm tiếng Anh mỗi khi Pip trả lời',
                                      style: ts(11,
                                          w: FontWeight.w500, c: C.soft)),
                                ],
                              ),
                            ),
                            Switch(
                              value: autoSpeak,
                              activeThumbColor: C.success,
                              onChanged: (v) =>
                                  setModalState(() => autoSpeak = v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      PopBtn(
                        'Lưu cài đặt AI',
                        icon: Icons.check_circle,
                        color: C.success,
                        textColor: C.ink,
                        onTap: () async {
                          await _ai.saveConfig(
                            AiChatConfig(
                              provider: selectedProvider,
                              geminiApiKey: geminiC.text.trim(),
                              groqApiKey: groqC.text.trim(),
                              autoSpeak: autoSpeak,
                            ),
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (mounted) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Đã chuyển sang ${selectedProvider.label}'),
                                ),
                              );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scenarioChip(AiScenario sc) {
    final active = sc.id == _scenario.id;
    return GestureDetector(
      onTap: _thinking
          ? null
          : () {
              if (!active) _initScenario(sc);
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: pop(
          active ? C.warning : C.paper,
          radius: 99,
          shadow: active ? 2 : 1,
          border: 1.8,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              sc.shortTitle,
              style: ts(11.5, w: FontWeight.w800, c: C.ink),
            ),
            const SizedBox(width: 4),
            Text(
              sc.level,
              style: ts(9.5, w: FontWeight.w700, c: C.soft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(_ChatMessage m) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment:
            m.isAi ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment:
                m.isAi ? MainAxisAlignment.start : MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (m.isAi) ...[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: C.warning,
                    shape: BoxShape.circle,
                    border: Border.all(color: C.ink, width: 2),
                  ),
                  child: const Center(child: Pip(size: 26)),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 300),
                  padding: const EdgeInsets.all(12),
                  decoration: pop(
                    m.isAi ? C.paper : C.primary,
                    radius: 16,
                    shadow: 2,
                    border: 2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => speak(m.text),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: pop(
                                m.isAi ? C.sky : C.paper,
                                circle: true,
                                shadow: 0,
                                border: 1.8,
                              ),
                              child: const Icon(Icons.volume_up,
                                  size: 17, color: C.ink),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              m.text,
                              style: ts(
                                14.5,
                                w: FontWeight.w600,
                                c: m.isAi ? C.ink : Colors.white,
                                h: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (m.isAi && m.translation.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        if (m.showTranslation)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: C.cream,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: C.ink.withValues(alpha: 0.25)),
                            ),
                            child: Text(
                              m.translation,
                              style: ts(12.5,
                                  w: FontWeight.w500, c: C.soft, h: 1.3),
                            ),
                          ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: () => setState(() =>
                                  m.showTranslation = !m.showTranslation),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.translate,
                                      size: 13, color: C.primary),
                                  const SizedBox(width: 4),
                                  Text(
                                    m.showTranslation
                                        ? 'Ẩn bản dịch'
                                        : 'Dịch tiếng Việt',
                                    style: ts(11.5,
                                        w: FontWeight.w800, c: C.primary),
                                  ),
                                ],
                              ),
                            ),
                            if (m.providerLabel.isNotEmpty)
                              Text(
                                m.score != null
                                    ? '${m.providerLabel} · ${m.score}%'
                                    : m.providerLabel,
                                style:
                                    ts(10.5, w: FontWeight.w600, c: C.soft),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (!m.isAi && m.correction.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 32),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 300),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: C.warning.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.ink, width: 1.5),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lightbulb, size: 15, color: C.ink),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        m.correction,
                        style: ts(12, w: FontWeight.w600, h: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AiChatConfig>(
      valueListenable: _ai.config,
      builder: (context, cfg, _) => Column(
        children: [
          // 1. Thanh trạng thái AI + nút cài đặt / loa / làm mới
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: pop(C.success, radius: 99, shadow: 1, border: 1.8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.bolt, size: 14, color: C.ink),
                      const SizedBox(width: 4),
                      Text(
                        '${cfg.provider.shortBadge} · $_turnsCount lượt',
                        style: ts(11, w: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                _smallIconBtn(
                  icon: cfg.autoSpeak ? Icons.volume_up : Icons.volume_off,
                  tooltip:
                      cfg.autoSpeak ? 'Tự đọc: Đang bật' : 'Tự đọc: Đang tắt',
                  color: cfg.autoSpeak ? C.sky : C.paper,
                  onTap: () => _ai.saveConfig(
                    cfg.copyWith(autoSpeak: !cfg.autoSpeak),
                  ),
                ),
                const SizedBox(width: 6),
                _smallIconBtn(
                  icon: Icons.tune,
                  tooltip: 'Cài đặt AI Chat',
                  color: C.warning,
                  onTap: _openAiSettings,
                ),
                const SizedBox(width: 6),
                _smallIconBtn(
                  icon: Icons.replay,
                  tooltip: 'Bắt đầu lại cuộc trò chuyện',
                  color: C.paper,
                  onTap: _thinking ? null : () => _initScenario(_scenario),
                ),
              ],
            ),
          ),

          // 2. Hiển thị đầy đủ 6 tình huống bằng Wrap (không bao giờ bị cắt chữ hay kẹt cuộn!)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final s in kAiScenarios) _scenarioChip(s)],
              ),
            ),
          ),

          // 3. Khung tin nhắn hội thoại
          Expanded(
            child: ListView(
              controller: _sc,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: C.sky.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: C.ink, width: 1.5),
                    ),
                    child: Text(
                      '${_scenario.title} · Trình độ ${_scenario.level}',
                      style: ts(11.5, w: FontWeight.w800),
                    ),
                  ),
                ),
                for (final m in _msgs) _bubble(m),
                if (_thinking)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: C.warning,
                            shape: BoxShape.circle,
                            border: Border.all(color: C.ink, width: 2),
                          ),
                          child: const Center(child: Pip(size: 26)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: pop(C.paper, shadow: 2, border: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: C.primary),
                              ),
                              const SizedBox(width: 8),
                              Text('Pip AI đang trả lời…',
                                  style: ts(13, w: FontWeight.w600, c: C.soft)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // 4. Gợi ý câu trả lời tiếng Anh (hiển thị trọn vẹn từng câu, không bao giờ bị cắt ngang!)
          if (_suggestions.isNotEmpty && !_thinking)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              decoration: BoxDecoration(
                color: C.cream,
                border: Border(
                  top: BorderSide(color: C.ink.withValues(alpha: 0.2), width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showSuggestions = !_showSuggestions),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome,
                            size: 13, color: C.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Gợi ý trả lời (nhấn để gửi)',
                          style: ts(11, w: FontWeight.w800, c: C.soft),
                        ),
                        const Spacer(),
                        Icon(
                          _showSuggestions
                              ? Icons.keyboard_arrow_down
                              : Icons.keyboard_arrow_up,
                          size: 16,
                          color: C.soft,
                        ),
                      ],
                    ),
                  ),
                  if (_showSuggestions) ...[
                    const SizedBox(height: 5),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 122),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final hint in _suggestions.take(3))
                              GestureDetector(
                                onTap: () => _sendText(hint),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 5),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: pop(C.paper,
                                      radius: 12, shadow: 1, border: 1.5),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          hint,
                                          style: ts(12,
                                              w: FontWeight.w700, h: 1.25),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(Icons.send_rounded,
                                          size: 13, color: C.primary),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // 5. Thanh nhập liệu kép: Gõ tiếng Anh + Nói qua Micro
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: const BoxDecoration(
              color: C.paper,
              border: Border(top: BorderSide(color: C.ink, width: 2.5)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_listening || _statusNote.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      _listening
                          ? (_liveTranscript.isEmpty
                              ? 'Đang nghe… hãy nói tiếng Anh hoặc nhấn micro để gửi'
                              : '"$_liveTranscript"')
                          : _statusNote,
                      textAlign: TextAlign.center,
                      style: ts(12,
                          w: FontWeight.w600,
                          c: _listening ? C.errorDark : C.soft),
                    ),
                  ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _thinking ? null : _toggleMic,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: pop(
                          _listening ? C.error : C.warning,
                          circle: true,
                          shadow: 2,
                          border: 2,
                        ),
                        child: Icon(
                          _listening ? Icons.stop : Icons.mic,
                          size: 22,
                          color: C.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        decoration: pop(Colors.white,
                            radius: 14, shadow: 2, border: 2),
                        child: TextField(
                          controller: _inputC,
                          enabled: !_thinking,
                          textInputAction: TextInputAction.send,
                          onSubmitted: _sendText,
                          style: ts(14, w: FontWeight.w500),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Nhập hoặc nói tiếng Anh…',
                            hintStyle: ts(13, w: FontWeight.w500, c: C.soft),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _thinking ? null : () => _sendText(_inputC.text),
                      child: Opacity(
                        opacity: _thinking ? 0.5 : 1,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: pop(
                            C.primary,
                            radius: 14,
                            shadow: 2,
                            border: 2,
                          ),
                          child: const Icon(
                            Icons.send_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallIconBtn({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback? onTap,
  }) =>
      Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 34,
            height: 34,
            decoration: pop(color, radius: 10, shadow: 1.5, border: 1.8),
            child: Icon(icon, size: 17, color: C.ink),
          ),
        ),
      );
}
