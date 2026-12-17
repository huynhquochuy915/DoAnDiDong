import '../models/vocab_card.dart';

int _inDays(int d) =>
    DateTime.now().add(Duration(days: d)).millisecondsSinceEpoch;

/// Từ mẫu cho lần chạy đầu tiên
List<VocabCard> starterCards() => [
      VocabCard(1, 'Appointment', 'cuộc hẹn', '/əˈpɔɪntmənt/',
          'I have a dentist appointment at noon.', saved: true, box: 1),
      VocabCard(2, 'Schedule', 'lịch trình', '/ˈʃedjuːl/',
          'What is your schedule for Friday?', box: 2),
      VocabCard(3, 'Borrow', 'mượn', '/ˈbɒrəʊ/',
          'Can I borrow your pen, please?', saved: true),
      VocabCard(4, 'Delicious', 'ngon', '/dɪˈlɪʃəs/',
          'This soup is absolutely delicious.', box: 3, dueAtMs: _inDays(3)),
      VocabCard(5, 'Neighbour', 'hàng xóm', '/ˈneɪbə/',
          'My neighbour has a friendly dog.', box: 2, dueAtMs: _inDays(2)),
    ];
