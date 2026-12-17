import 'package:flutter_test/flutter_test.dart';

import 'package:ungdunghoctienganh/firebase/firebase_options.dart';
import 'package:ungdunghoctienganh/firebase/firebase_service.dart';
import 'package:ungdunghoctienganh/models/app_state.dart';
import 'package:ungdunghoctienganh/models/prefs.dart';
import 'package:ungdunghoctienganh/services/ai_chat_service.dart';

void main() {
  group('Firebase Options & Cloud Document Mapping', () {
    test('parseFirebaseConfigText nhận diện cả JSON lẫn JS snippet từ Firebase Console', () {
      const jsSnippet = '''
        const firebaseConfig = {
          apiKey: "AIzaSyDemoKey1234567890",
          authDomain: "english-nhom9.firebaseapp.com",
          projectId: "english-nhom9",
          storageBucket: "english-nhom9.firebasestorage.app",
          messagingSenderId: "987654321000",
          appId: "1:987654321000:web:abcdef123456"
        };
      ''';

      final opts = DefaultFirebaseOptions.parseFirebaseConfigText(jsSnippet);
      expect(opts, isNotNull);
      expect(opts!.projectId, 'english-nhom9');
      expect(opts.apiKey, 'AIzaSyDemoKey1234567890');
      expect(opts.messagingSenderId, '987654321000');
      expect(opts.appId, '1:987654321000:web:abcdef123456');
      expect(DefaultFirebaseOptions.isValidOptions(opts), isTrue);

      // Cấu hình thật hoctienganh-nhom9 đã được gắn cho Web & Android
      expect(DefaultFirebaseOptions.isValidOptions(DefaultFirebaseOptions.web), isTrue);
      expect(DefaultFirebaseOptions.isValidOptions(DefaultFirebaseOptions.android), isTrue);
      expect(DefaultFirebaseOptions.web.projectId, 'hoctienganh-nhom9');
      expect(DefaultFirebaseOptions.android.projectId, 'hoctienganh-nhom9');

      // Chuỗi placeholder không bị nhận nhầm là hợp lệ
      expect(
        DefaultFirebaseOptions.parseFirebaseConfigText(
          '{"apiKey":"YOUR_KEY","appId":"YOUR_APP","messagingSenderId":"YOUR_ID","projectId":"YOUR_PROJ"}',
        ),
        isNull,
      );
    });

    test('buildUserDocument chuyển đổi AppState sang Firestore document đầy đủ trường', () {
      final state = AppState(
        userId: 3,
        name: 'Tuan Khang',
        prefs: const Prefs('Beginner', 'Travel', 15),
        xp: 320,
        hearts: 5,
        streak: 6,
        done: 4,
        lastStudy: '2026-12-03',
        loggedIn: true,
        cards: [],
      );
      final doc = FirebaseService.buildUserDocument(state, email: 'khang@huit.edu.vn');
      expect(doc['name'], 'Tuan Khang');
      expect(doc['email'], 'khang@huit.edu.vn');
      expect(doc['xp'], 320);
      expect(doc['streak'], 6);
      expect(doc['done'], 4);
      expect(doc['prefs']['minutes'], 15);
      expect(doc['updatedAtMs'], isA<int>());
    });
  });

  group('AI Chat Service - Parsing & Offline Fallback', () {
    test('parseTutorResponse giải mã JSON thuần và JSON bọc trong markdown code fence', () {
      final cafe = kAiScenarios.first;
      const wrappedJson = '''
```json
{
  "reply": "Sure! Would you like it hot or iced?",
  "translation": "Được chứ! Bạn muốn nóng hay đá?",
  "correction": "Nên nói: I would like a coffee, please.",
  "suggestions": ["Iced, please.", "Hot with milk, please."],
  "score": 91
}
```
''';

      final res = AiChatService.parseTutorResponse(
        wrappedJson,
        scenario: cafe,
        providerLabel: 'Pollinations AI',
      );
      expect(res.reply, 'Sure! Would you like it hot or iced?');
      expect(res.translation, contains('nóng hay đá'));
      expect(res.correction, contains('I would like a coffee'));
      expect(res.suggestions.length, 2);
      expect(res.score, 91);
      expect(res.isOfflineFallback, isFalse);
    });

    test('parseTutorResponse vẫn hoạt động an toàn nếu API trả văn bản thuần', () {
      final res = AiChatService.parseTutorResponse(
        'Great job! What else would you like to order?',
        scenario: kAiScenarios.first,
        providerLabel: 'Pollinations AI',
      );
      expect(res.reply, 'Great job! What else would you like to order?');
      expect(res.suggestions, isNotEmpty);
      expect(res.score, 85);
    });

    test('buildOfflineFallback phản hồi đúng ngữ cảnh và góp ý lỗi ngữ pháp cơ bản', () {
      final res = AiChatService.buildOfflineFallback(
        scenario: kAiScenarios.first,
        userMessage: 'I want buy hot coffee',
      );
      expect(res.isOfflineFallback, isTrue);
      expect(res.reply, isNotEmpty);
      expect(res.translation, isNotEmpty);
      expect(res.correction, contains('want to buy'));
      expect(res.suggestions.length, greaterThanOrEqualTo(2));
    });

    test('Có đủ 6 chủ đề hội thoại nhập vai với dữ liệu đầy đủ', () {
      expect(kAiScenarios.length, 6);
      for (final sc in kAiScenarios) {
        expect(sc.openingEn, isNotEmpty);
        expect(sc.openingVi, isNotEmpty);
        expect(sc.starterHints.length, greaterThanOrEqualTo(2));
      }
    });
  });
}
