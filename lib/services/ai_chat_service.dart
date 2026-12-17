import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/logger.dart';

/// Các nhà cung cấp AI API hỗ trợ cho tính năng AI Conversation.
enum AiProvider {
  pollinationsFree,
  gemini,
  groq,
}

extension AiProviderMeta on AiProvider {
  String get id {
    switch (this) {
      case AiProvider.pollinationsFree:
        return 'pollinations';
      case AiProvider.gemini:
        return 'gemini';
      case AiProvider.groq:
        return 'groq';
    }
  }

  String get label {
    switch (this) {
      case AiProvider.pollinationsFree:
        return 'Pollinations AI (Miễn phí)';
      case AiProvider.gemini:
        return 'Google Gemini 3.5';
      case AiProvider.groq:
        return 'Groq GPT-OSS';
    }
  }

  String get shortBadge {
    switch (this) {
      case AiProvider.pollinationsFree:
        return 'AI Miễn phí';
      case AiProvider.gemini:
        return 'Gemini AI';
      case AiProvider.groq:
        return 'Groq AI';
    }
  }

  bool get requiresKey => this != AiProvider.pollinationsFree;

  static AiProvider fromId(String? id) {
    switch (id) {
      case 'gemini':
        return AiProvider.gemini;
      case 'groq':
        return AiProvider.groq;
      default:
        return AiProvider.pollinationsFree;
    }
  }
}

/// Một tình huống nhập vai giao tiếp tiếng Anh với Pip.
class AiScenario {
  final String id;
  final String shortTitle;
  final String title;
  final String level;
  final String rolePrompt;
  final String openingEn;
  final String openingVi;
  final List<String> starterHints;

  const AiScenario({
    required this.id,
    required this.shortTitle,
    required this.title,
    required this.level,
    required this.rolePrompt,
    required this.openingEn,
    required this.openingVi,
    required this.starterHints,
  });
}

/// Danh sách 6 chủ đề hội thoại nhập vai tương tác trực tiếp với AI.
const List<AiScenario> kAiScenarios = [
  AiScenario(
    id: 'cafe',
    shortTitle: 'Quán cà phê',
    title: 'Gọi món tại Sunny Café',
    level: 'A1',
    rolePrompt:
        'You are Pip, a friendly barista at Sunny Café. Help the learner order drinks, snacks, sizes, hot/iced, and pay naturally.',
    openingEn:
        'Hi there! Welcome to Sunny Café. What can I get for you today?',
    openingVi:
        'Xin chào! Chào mừng đến Sunny Café. Hôm nay bạn muốn gọi món gì nào?',
    starterHints: [
      'I would like an iced latte, please.',
      'Can I have a hot coffee and a croissant?',
      'What do you recommend today?',
    ],
  ),
  AiScenario(
    id: 'travel',
    shortTitle: 'Du lịch',
    title: 'Nhận phòng khách sạn',
    level: 'A2',
    rolePrompt:
        'You are Pip, a helpful hotel receptionist & travel assistant. Help the learner check in, ask about rooms, Wi-Fi, breakfast, or local directions.',
    openingEn:
        'Welcome to Sunrise Hotel! Do you have a reservation with us today?',
    openingVi:
        'Chào mừng đến Khách sạn Sunrise! Hôm nay bạn đã đặt phòng trước chưa?',
    starterHints: [
      'Yes, I booked a single room for two nights.',
      'What time is breakfast served?',
      'Could you give me the Wi-Fi password?',
    ],
  ),
  AiScenario(
    id: 'interview',
    shortTitle: 'Phỏng vấn',
    title: 'Luyện phỏng vấn xin việc',
    level: 'B1',
    rolePrompt:
        'You are Pip, a warm hiring manager conducting a beginner-friendly English job interview for a student/junior tech role. Ask one clear question at a time.',
    openingEn:
        'Hello! Thanks for coming today. Could you briefly introduce yourself?',
    openingVi:
        'Xin chào! Cảm ơn bạn đã đến hôm nay. Bạn có thể giới thiệu ngắn gọn về bản thân không?',
    starterHints: [
      'Hi! I am a computer science student who loves mobile apps.',
      'I enjoy teamwork and building Flutter projects.',
      'My strength is learning new technologies quickly.',
    ],
  ),
  AiScenario(
    id: 'shopping',
    shortTitle: 'Mua sắm',
    title: 'Mua sắm quần áo',
    level: 'A1',
    rolePrompt:
        'You are Pip, a cheerful shop assistant in a clothing store. Help the learner ask about sizes, colors, prices, and trying clothes on.',
    openingEn:
        'Hello! Welcome to Pip Style Shop. Are you looking for anything special today?',
    openingVi:
        'Xin chào! Chào mừng đến cửa hàng Pip Style. Hôm nay bạn đang tìm món đồ nào?',
    starterHints: [
      'I am looking for a blue T-shirt in medium size.',
      'How much is this jacket?',
      'Can I try this on, please?',
    ],
  ),
  AiScenario(
    id: 'doctor',
    shortTitle: 'Khám bệnh',
    title: 'Tại phòng khám',
    level: 'A2',
    rolePrompt:
        'You are Pip, a kind English-speaking doctor doing a simple roleplay check-up. Ask about symptoms and give simple everyday English advice.',
    openingEn:
        'Good morning! Please have a seat. How are you feeling today?',
    openingVi:
        'Chào buổi sáng! Mời bạn ngồi. Hôm nay bạn cảm thấy trong người thế nào?',
    starterHints: [
      'I have had a headache and a sore throat since yesterday.',
      'I feel a bit tired and have a mild fever.',
      'Should I take some medicine and rest?',
    ],
  ),
  AiScenario(
    id: 'free',
    shortTitle: 'Tự do',
    title: 'Trò chuyện tự do với Pip',
    level: 'Mọi cấp',
    rolePrompt:
        'You are Pip, a cheerful English speaking buddy for Vietnamese learners. Chat naturally about any topic the learner brings up (hobbies, movies, study, daily life).',
    openingEn:
        'Hey friend! I am Pip, your AI English partner. What would you like to talk about today?',
    openingVi:
        'Chào bạn! Mình là Pip, bạn đồng hành luyện tiếng Anh AI của bạn. Hôm nay bạn muốn trò chuyện về chủ đề gì?',
    starterHints: [
      'Let us talk about my favorite movies!',
      'How can I improve my English speaking?',
      'Tell me about your day, Pip!',
    ],
  ),
];

/// Một lượt trong lịch sử gửi cho AI API.
class AiChatTurn {
  final String role; // 'user' | 'assistant'
  final String content;
  const AiChatTurn({required this.role, required this.content});
}

/// Kết quả phản hồi có cấu trúc từ AI Tutor API.
class AiTutorReply {
  final String reply;
  final String translation;
  final String correction;
  final List<String> suggestions;
  final int score;
  final String providerLabel;
  final bool isOfflineFallback;
  final String? fallbackHint;

  const AiTutorReply({
    required this.reply,
    required this.translation,
    required this.correction,
    required this.suggestions,
    required this.score,
    required this.providerLabel,
    this.isOfflineFallback = false,
    this.fallbackHint,
  });
}

/// Cấu hình AI lưu cục bộ trong SharedPreferences.
class AiChatConfig {
  final AiProvider provider;
  final String geminiApiKey;
  final String groqApiKey;
  final bool autoSpeak;

  const AiChatConfig({
    this.provider = AiProvider.pollinationsFree,
    this.geminiApiKey = '',
    this.groqApiKey = '',
    this.autoSpeak = true,
  });

  AiChatConfig copyWith({
    AiProvider? provider,
    String? geminiApiKey,
    String? groqApiKey,
    bool? autoSpeak,
  }) =>
      AiChatConfig(
        provider: provider ?? this.provider,
        geminiApiKey: geminiApiKey ?? this.geminiApiKey,
        groqApiKey: groqApiKey ?? this.groqApiKey,
        autoSpeak: autoSpeak ?? this.autoSpeak,
      );
}

/// Dịch vụ gọi API AI Chat thực tế cho tab AI Conversation:
///  - Mặc định dùng Pollinations OpenAI-compatible API (miễn phí, không cần key, chạy ngay lập tức)
///  - Hỗ trợ chuyển sang Google Gemini 2.5 Flash hoặc Groq Llama 3.3 khi nhập API key
///  - Tự động sửa lỗi ngữ pháp, dịch tiếng Việt, gợi ý câu trả lời tiếp theo
///  - Dự phòng thông minh khi mất kết nối mạng (không bao giờ lỗi app)
class AiChatService {
  AiChatService._();
  static final AiChatService instance = AiChatService._();

  static const _kProviderKey = 'ai_chat_provider_v1';
  static const _kGeminiKey = 'ai_chat_gemini_key_v1';
  static const _kGroqKey = 'ai_chat_groq_key_v1';
  static const _kAutoSpeakKey = 'ai_chat_autospeak_v1';

  static const _envGeminiKey =
      String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
  static const _envGroqKey =
      String.fromEnvironment('GROQ_API_KEY', defaultValue: '');

  final ValueNotifier<AiChatConfig> config =
      ValueNotifier<AiChatConfig>(const AiChatConfig());

  bool _loaded = false;

  /// API key lưu trong kho mã hóa của hệ điều hành (Android Keystore / iOS Keychain),
  /// không còn lưu dạng văn bản thường trong SharedPreferences.
  static const _secure = FlutterSecureStorage();

  Future<AiChatConfig> loadConfig() async {
    if (_loaded) return config.value;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();

      // Chuyển key cũ (SharedPreferences, văn bản thường) sang kho mã hóa rồi xóa đi
      for (final k in [_kGeminiKey, _kGroqKey]) {
        final legacy = prefs.getString(k);
        if (legacy != null && legacy.isNotEmpty) {
          await _secure.write(key: k, value: legacy);
        }
        if (legacy != null) await prefs.remove(k);
      }

      final provider = AiProviderMeta.fromId(prefs.getString(_kProviderKey));
      final geminiKey = await _readSecret(_kGeminiKey) ?? _envGeminiKey;
      final groqKey = await _readSecret(_kGroqKey) ?? _envGroqKey;
      final autoSpeak = prefs.getBool(_kAutoSpeakKey) ?? true;
      config.value = AiChatConfig(
        provider: provider,
        geminiApiKey: geminiKey,
        groqApiKey: groqKey,
        autoSpeak: autoSpeak,
      );
    } catch (e, st) {
      logError('AiChatService.loadConfig', e, st);
    }
    return config.value;
  }

  Future<void> saveConfig(AiChatConfig next) async {
    config.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kProviderKey, next.provider.id);
      await prefs.setBool(_kAutoSpeakKey, next.autoSpeak);
      await _writeSecret(_kGeminiKey, next.geminiApiKey.trim());
      await _writeSecret(_kGroqKey, next.groqApiKey.trim());
    } catch (e, st) {
      logError('AiChatService.saveConfig', e, st);
    }
  }

  Future<String?> _readSecret(String key) async {
    try {
      final v = await _secure.read(key: key);
      return (v == null || v.isEmpty) ? null : v;
    } catch (e, st) {
      logError('AiChatService._readSecret', e, st);
      return null;
    }
  }

  Future<void> _writeSecret(String key, String value) => value.isEmpty
      ? _secure.delete(key: key)
      : _secure.write(key: key, value: value);

  /// Tạo system prompt yêu cầu AI trả về JSON chuẩn cho việc học tiếng Anh.
  static String buildSystemPrompt(AiScenario scenario) => '''
${scenario.rolePrompt}
Learner target level: ${scenario.level}.
Keep your English reply friendly, natural, and concise (1-2 short sentences), ending with a gentle follow-up question so the conversation continues smoothly.
If the learner writes in Vietnamese, gently encourage them in English and provide the English way to say it in "correction".
If the learner makes a grammar or phrasing mistake in English, give a concise, encouraging fix in "correction" (in Vietnamese + correct English phrase). If their English is already natural and correct, leave "correction" as "".
Respond ONLY with valid JSON (no markdown fences, no extra text) using this exact schema:
{
  "reply": "Your natural English reply here",
  "translation": "Bản dịch tiếng Việt tự nhiên của câu reply",
  "correction": "Gợi ý sửa ngữ pháp ngắn gọn nếu có lỗi, hoặc chuỗi rỗng",
  "suggestions": ["Short natural English reply option 1", "Short natural English reply option 2"],
  "score": 88
}
Where "score" is an integer 60-100 rating the learner's English grammar & clarity in their latest message.
''';

  /// Gửi tin nhắn người học lên AI API đang chọn và nhận phản hồi có cấu trúc.
  Future<AiTutorReply> sendMessage({
    required AiScenario scenario,
    required List<AiChatTurn> history,
    required String userMessage,
    http.Client? client,
  }) async {
    final cfg = await loadConfig();
    final httpClient = client ?? http.Client();
    final ownClient = client == null;

    try {
      switch (cfg.provider) {
        case AiProvider.gemini:
          if (cfg.geminiApiKey.trim().isNotEmpty) {
            return await _callGemini(
              httpClient,
              apiKey: cfg.geminiApiKey.trim(),
              scenario: scenario,
              history: history,
              userMessage: userMessage,
            );
          }
          // Chưa nhập key -> tự dùng Free API để vẫn trả lời thực tế
          return await _callPollinations(
            httpClient,
            scenario: scenario,
            history: history,
            userMessage: userMessage,
          );

        case AiProvider.groq:
          if (cfg.groqApiKey.trim().isNotEmpty) {
            return await _callGroq(
              httpClient,
              apiKey: cfg.groqApiKey.trim(),
              scenario: scenario,
              history: history,
              userMessage: userMessage,
            );
          }
          return await _callPollinations(
            httpClient,
            scenario: scenario,
            history: history,
            userMessage: userMessage,
          );

        case AiProvider.pollinationsFree:
          return await _callPollinations(
            httpClient,
            scenario: scenario,
            history: history,
            userMessage: userMessage,
          );
      }
    } catch (e) {
      debugPrint('AiChatService API error (${cfg.provider.id}): $e');
      final isRateLimited = e.toString().contains('HTTP 402') ||
          e.toString().contains('HTTP 429');
      // Nếu Gemini/Groq lỗi key hoặc quota -> thử fallback qua Pollinations Free trước
      if (cfg.provider != AiProvider.pollinationsFree) {
        try {
          return await _callPollinations(
            httpClient,
            scenario: scenario,
            history: history,
            userMessage: userMessage,
          );
        } catch (e, st) {
          logError('ai_chat_service.sendMessage', e, st);
        }
      }
      // Dự phòng thông minh khi mất mạng hoặc Free API đang chờ hồi (45s)
      return buildOfflineFallback(
        scenario: scenario,
        userMessage: userMessage,
        turnIndex: history.length ~/ 2,
        fallbackHint: isRateLimited
            ? 'AI miễn phí đang chờ hồi (~45 giây) — Pip tạm trả lời bằng Trợ lý thông minh. Nhấn nút cài đặt để thêm Gemini/Groq key nếu muốn không giới hạn.'
            : 'Đang mất kết nối mạng — Pip tạm trả lời bằng Trợ lý ngoại tuyến.',
      );
    } finally {
      if (ownClient) httpClient.close();
    }
  }

  Future<AiTutorReply> _callPollinations(
    http.Client client, {
    required AiScenario scenario,
    required List<AiChatTurn> history,
    required String userMessage,
  }) async {
    final recent = history.length > 10
        ? history.sublist(history.length - 10)
        : history;
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': buildSystemPrompt(scenario)},
      for (final h in recent) {'role': h.role, 'content': h.content},
      {'role': 'user', 'content': userMessage},
    ];

    final resp = await client
        .post(
          Uri.parse('https://text.pollinations.ai/openai'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'model': 'openai',
            'messages': messages,
            'temperature': 0.7,
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Pollinations HTTP ${resp.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
    final content =
        (decoded['choices']?[0]?['message']?['content'] as String?)?.trim() ??
            '';
    if (content.isEmpty) {
      throw Exception('Empty response from Pollinations');
    }
    return parseTutorResponse(
      content,
      scenario: scenario,
      providerLabel: 'Pollinations AI',
    );
  }

  Future<AiTutorReply> _callGemini(
    http.Client client, {
    required String apiKey,
    required AiScenario scenario,
    required List<AiChatTurn> history,
    required String userMessage,
  }) async {
    final recent = history.length > 10
        ? history.sublist(history.length - 10)
        : history;
    final contents = <Map<String, dynamic>>[
      for (final h in recent)
        {
          'role': h.role == 'assistant' ? 'model' : 'user',
          'parts': [
            {'text': h.content},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': userMessage},
        ],
      },
    ];

    final uri = Uri.parse(
  'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent',
);
    final resp = await client
        .post(
          uri,
          headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
          body: jsonEncode({
            'system_instruction': {
              'parts': [
                {'text': buildSystemPrompt(scenario)},
              ],
            },
            'contents': contents,
            'generationConfig': {
              'temperature': 0.7,
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Gemini HTTP ${resp.statusCode}: ${resp.body}');
    }

    final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
    final content = (decoded['candidates']?[0]?['content']?['parts']?[0]
            ?['text'] as String?)
        ?.trim();
    if (content == null || content.isEmpty) {
      throw Exception('Empty response from Gemini');
    }
    return parseTutorResponse(
      content,
      scenario: scenario,
      providerLabel: 'Google Gemini 3.5',
    );
  }

  Future<AiTutorReply> _callGroq(
    http.Client client, {
    required String apiKey,
    required AiScenario scenario,
    required List<AiChatTurn> history,
    required String userMessage,
  }) async {
    final recent = history.length > 10
        ? history.sublist(history.length - 10)
        : history;
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': buildSystemPrompt(scenario)},
      for (final h in recent) {'role': h.role, 'content': h.content},
      {'role': 'user', 'content': userMessage},
    ];

    final resp = await client
        .post(
          Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': 'openai/gpt-oss-120b',
            'messages': messages,
            'temperature': 0.7,
            'response_format': {'type': 'json_object'},
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Groq HTTP ${resp.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
    final content =
        (decoded['choices']?[0]?['message']?['content'] as String?)?.trim() ??
            '';
    if (content.isEmpty) {
      throw Exception('Empty response from Groq');
    }
    return parseTutorResponse(
      content,
      scenario: scenario,
      providerLabel: 'Groq GPT-OSS',
    );
  }

  /// Giải mã JSON trả về từ AI (chịu được markdown code block hoặc văn bản thường).
  static AiTutorReply parseTutorResponse(
    String raw, {
    required AiScenario scenario,
    required String providerLabel,
  }) {
    var cleaned = raw.trim();
    // Bóc markdown ```json ... ``` nếu có
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    Map<String, dynamic>? jsonMap;
    try {
      final d = jsonDecode(cleaned);
      if (d is Map<String, dynamic>) jsonMap = d;
    } catch (_) {
      // Thử tìm khối {...} nằm giữa văn bản
      final start = cleaned.indexOf('{');
      final end = cleaned.lastIndexOf('}');
      if (start >= 0 && end > start) {
        try {
          final d = jsonDecode(cleaned.substring(start, end + 1));
          if (d is Map<String, dynamic>) jsonMap = d;
        } catch (e, st) {
          logError('ai_chat_service.parseTutorResponse', e, st);
        }
      }
    }

    if (jsonMap != null) {
      final reply = (jsonMap['reply'] as String?)?.trim() ?? '';
      final translation = (jsonMap['translation'] as String?)?.trim() ?? '';
      final correction = (jsonMap['correction'] as String?)?.trim() ?? '';
      final rawSugs = jsonMap['suggestions'];
      final sugs = <String>[];
      if (rawSugs is List) {
        for (final item in rawSugs) {
          final t = item.toString().trim();
          if (t.isNotEmpty) sugs.add(t);
        }
      }
      final rawScore = jsonMap['score'];
      final score = (rawScore is num ? rawScore.round() : 85).clamp(60, 100);
      if (reply.isNotEmpty) {
        return AiTutorReply(
          reply: reply,
          translation: translation,
          correction: correction,
          suggestions: sugs.isNotEmpty ? sugs.take(3).toList() : scenario.starterHints.take(2).toList(),
          score: score,
          providerLabel: providerLabel,
        );
      }
    }

    // Dự phòng nếu API trả lời plain text thay vì JSON
    return AiTutorReply(
      reply: cleaned.isEmpty
          ? "That's great! Tell me a bit more in English."
          : cleaned,
      translation: '',
      correction: '',
      suggestions: scenario.starterHints.take(2).toList(),
      score: 85,
      providerLabel: providerLabel,
    );
  }

  /// Trợ lý dự phòng ngoại tuyến hoặc khi Free AI đang hồi hạn mức.
  static AiTutorReply buildOfflineFallback({
    required AiScenario scenario,
    required String userMessage,
    int turnIndex = 0,
    String? fallbackHint,
  }) {
    final lower = userMessage.toLowerCase();
    var correction = '';
    var score = 86;

    if (RegExp(r'\bi is\b').hasMatch(lower)) {
      correction = 'Mẹo ngữ pháp: Dùng "I am" thay vì "I is".';
      score = 74;
    } else if (RegExp(r'\bwant buy\b').hasMatch(lower)) {
      correction =
          'Mẹo ngữ pháp: Dùng "want to buy" hoặc tự nhiên hơn là "I would like...".';
      score = 76;
    } else if (RegExp(r'\ba [aeiou]\w*').hasMatch(lower)) {
      correction =
          'Mẹo mạo từ: Dùng "an" trước danh từ bắt đầu bằng nguyên âm (a, e, i, o, u).';
      score = 78;
    } else if (RegExp(r'\bgo .* yesterday\b').hasMatch(lower)) {
      correction = 'Mẹo thì quá khứ: Với "yesterday", hãy dùng "went" thay vì "go".';
      score = 75;
    } else if (userMessage.trim().split(RegExp(r'\s+')).length <= 2) {
      correction = 'Gợi ý: Hãy thử nói thành câu đầy đủ để luyện phản xạ tự nhiên hơn nhé!';
      score = 80;
    }

    String reply;
    String vi;
    List<String> sugs;

    switch (scenario.id) {
      case 'cafe':
        if (lower.contains('much') || lower.contains('pay') || lower.contains('bill') || turnIndex >= 2) {
          reply = 'That will be four dollars fifty. Would you like to pay by card or cash?';
          vi = 'Tổng cộng hết 4 đô la 50 xu. Bạn muốn thanh toán bằng thẻ hay tiền mặt?';
          sugs = ['I will pay by card, please.', 'Here is the cash. Thank you!'];
        } else if (lower.contains('hot') || lower.contains('iced') || lower.contains('cold') || turnIndex == 1) {
          reply = 'Great choice! Would you like anything to eat with your drink?';
          vi = 'Lựa chọn tuyệt vời! Bạn có muốn gọi thêm món ăn nhẹ kèm đồ uống không?';
          sugs = ['Yes, a croissant please.', 'No, just the drink. How much is it?'];
        } else {
          reply = 'Sounds delicious! Would you like it hot or iced, and what size?';
          vi = 'Nghe ngon quá! Bạn muốn uống nóng hay đá, và cỡ nào ạ?';
          sugs = ['Iced, medium size please.', 'Hot and large, with a little milk.'];
        }
        break;
      case 'travel':
        reply = turnIndex.isEven
            ? 'Wonderful! Here is your key card for room 305. Do you need help with your luggage?'
            : 'Breakfast is served from 7:00 to 10:00 AM on the second floor. Anything else I can help with?';
        vi = turnIndex.isEven
            ? 'Tuyệt vời! Đây là thẻ phòng 305 của bạn. Bạn có cần hỗ trợ mang hành lý không?'
            : 'Bữa sáng phục vụ từ 7:00 đến 10:00 sáng ở tầng 2. Mình có thể hỗ trợ thêm gì không?';
        sugs = ['Yes, please. Thank you!', 'Could you recommend a good restaurant nearby?'];
        break;
      case 'interview':
        reply = turnIndex.isEven
            ? 'That sounds impressive! Can you share one project you are really proud of?'
            : 'Awesome teamwork experience! Where do you see yourself growing in the next two years?';
        vi = turnIndex.isEven
            ? 'Nghe thật ấn tượng! Bạn có thể chia sẻ một dự án mà bạn rất tự hào không?'
            : 'Kinh nghiệm làm việc nhóm rất tốt! Bạn muốn phát triển bản thân thế nào trong 2 năm tới?';
        sugs = [
          'I built a Flutter English learning app with my team.',
          'I want to become a strong mobile developer.',
        ];
        break;
      case 'shopping':
        reply = turnIndex.isEven
            ? 'We have that in stock! The fitting room is right over there. Would you like to try it on?'
            : 'It is 25 dollars, and we have a 10% student discount today. Would you like to take it?';
        vi = turnIndex.isEven
            ? 'Bên mình có sẵn mẫu đó! Phòng thử đồ ở ngay kia. Bạn có muốn thử không?'
            : 'Áo này giá 25 đô và hôm nay có ưu đãi giảm 10% cho sinh viên. Bạn lấy nhé?';
        sugs = ['Yes, where is the fitting room?', 'Great, I will take it!'];
        break;
      case 'doctor':
        reply = turnIndex.isEven
            ? 'I understand. Make sure to drink plenty of warm water and get enough rest. How long have you felt this way?'
            : 'Thank you for sharing. I will prescribe mild medicine for three days. Do you have any allergies?';
        vi = turnIndex.isEven
            ? 'Mình hiểu rồi. Bạn nhớ uống nhiều nước ấm và nghỉ ngơi đầy đủ nhé. Bạn thấy vậy bao lâu rồi?'
            : 'Cảm ơn bạn đã chia sẻ. Mình sẽ kê thuốc nhẹ uống 3 ngày. Bạn có bị dị ứng thuốc nào không?';
        sugs = ['For about two days.', 'No, I do not have any allergies.'];
        break;
      default:
        reply = turnIndex.isEven
            ? 'That is really interesting! Could you tell me more about why you enjoy that?'
            : 'I love hearing about that! How often do you spend time on it each week?';
        vi = turnIndex.isEven
            ? 'Thật thú vị! Bạn có thể kể thêm vì sao bạn thích điều đó không?'
            : 'Mình rất thích nghe điều đó! Mỗi tuần bạn dành bao nhiêu thời gian cho việc ấy?';
        sugs = [
          'Because it helps me relax after class.',
          'About three times a week with my friends.',
        ];
    }

    return AiTutorReply(
      reply: reply,
      translation: vi,
      correction: correction,
      suggestions: sugs,
      score: score,
      providerLabel: 'Ngoại tuyến · câu trả lời soạn sẵn (không phải AI)',
      isOfflineFallback: true,
      fallbackHint: fallbackHint,
    );
  }
}
