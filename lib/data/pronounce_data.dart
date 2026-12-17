/// Ngân hàng 18 câu luyện phát âm chia theo 3 cấp độ (A1, A2, B1).
/// Câu đầu tiên của cấp A1 giữ nguyên câu mẫu gốc "I want to learn English".
class PronounceSentence {
  final String level; // 'A1' | 'A2' | 'B1'
  final String topic;
  final List<String> words;
  final List<String> ipa;
  final String fullIpa;
  final String viMeaning;

  const PronounceSentence({
    required this.level,
    required this.topic,
    required this.words,
    required this.ipa,
    required this.fullIpa,
    required this.viMeaning,
  });

  String get text => words.join(' ');
}

const kPronounceLevels = <String>['A1', 'A2', 'B1'];

const kPronounceSentences = <PronounceSentence>[
  // ================================================================ Cấp A1 (6 câu)
  PronounceSentence(
    level: 'A1',
    topic: 'Giới thiệu',
    words: ['I', 'want', 'to', 'learn', 'English'],
    ipa: ['/aɪ/', '/wɒnt/', '/tuː/', '/lɜːn/', '/ˈɪŋɡlɪʃ/'],
    fullIpa: '/aɪ wɒnt tuː lɜːn ˈɪŋɡlɪʃ/',
    viMeaning: 'Tôi muốn học tiếng Anh.',
  ),
  PronounceSentence(
    level: 'A1',
    topic: 'Chào hỏi',
    words: ['Nice', 'to', 'meet', 'you', 'today'],
    ipa: ['/naɪs/', '/tuː/', '/miːt/', '/juː/', '/təˈdeɪ/'],
    fullIpa: '/naɪs tuː miːt juː təˈdeɪ/',
    viMeaning: 'Rất vui được gặp bạn hôm nay.',
  ),
  PronounceSentence(
    level: 'A1',
    topic: 'Quán cà phê',
    words: ['I', 'would', 'like', 'a', 'coffee'],
    ipa: ['/aɪ/', '/wʊd/', '/laɪk/', '/ə/', '/ˈkɒfi/'],
    fullIpa: '/aɪ wʊd laɪk ə ˈkɒfi/',
    viMeaning: 'Tôi muốn một ly cà phê.',
  ),
  PronounceSentence(
    level: 'A1',
    topic: 'Gia đình',
    words: ['My', 'family', 'is', 'very', 'happy'],
    ipa: ['/maɪ/', '/ˈfæməli/', '/ɪz/', '/ˈveri/', '/ˈhæpi/'],
    fullIpa: '/maɪ ˈfæməli ɪz ˈveri ˈhæpi/',
    viMeaning: 'Gia đình tôi rất hạnh phúc.',
  ),
  PronounceSentence(
    level: 'A1',
    topic: 'Sinh hoạt',
    words: ['I', 'wake', 'up', 'at', 'six'],
    ipa: ['/aɪ/', '/weɪk/', '/ʌp/', '/æt/', '/sɪks/'],
    fullIpa: '/aɪ weɪk ʌp æt sɪks/',
    viMeaning: 'Tôi thức dậy lúc sáu giờ.',
  ),
  PronounceSentence(
    level: 'A1',
    topic: 'Thời tiết',
    words: ['It', 'is', 'warm', 'and', 'sunny'],
    ipa: ['/ɪt/', '/ɪz/', '/wɔːm/', '/ænd/', '/ˈsʌni/'],
    fullIpa: '/ɪt ɪz wɔːm ænd ˈsʌni/',
    viMeaning: 'Trời ấm áp và có nắng.',
  ),

  // ================================================================ Cấp A2 (6 câu)
  PronounceSentence(
    level: 'A2',
    topic: 'Chỉ đường',
    words: ['Go', 'straight', 'and', 'turn', 'left', 'here'],
    ipa: ['/ɡəʊ/', '/streɪt/', '/ænd/', '/tɜːn/', '/left/', '/hɪə/'],
    fullIpa: '/ɡəʊ streɪt ænd tɜːn left hɪə/',
    viMeaning: 'Đi thẳng rồi rẽ trái ở đây.',
  ),
  PronounceSentence(
    level: 'A2',
    topic: 'Mua sắm',
    words: ['Can', 'I', 'try', 'this', 'jacket', 'on'],
    ipa: ['/kæn/', '/aɪ/', '/traɪ/', '/ðɪs/', '/ˈdʒækɪt/', '/ɒn/'],
    fullIpa: '/kæn aɪ traɪ ðɪs ˈdʒækɪt ɒn/',
    viMeaning: 'Tôi có thể thử chiếc áo khoác này không?',
  ),
  PronounceSentence(
    level: 'A2',
    topic: 'Khách sạn',
    words: ['I', 'have', 'a', 'hotel', 'reservation', 'today'],
    ipa: ['/aɪ/', '/hæv/', '/ə/', '/həʊˈtel/', '/ˌrezəˈveɪʃn/', '/təˈdeɪ/'],
    fullIpa: '/aɪ hæv ə həʊˈtel ˌrezəˈveɪʃn təˈdeɪ/',
    viMeaning: 'Tôi có đặt phòng khách sạn hôm nay.',
  ),
  PronounceSentence(
    level: 'A2',
    topic: 'Sân bay',
    words: ['Please', 'show', 'your', 'passport', 'at', 'gate'],
    ipa: ['/pliːz/', '/ʃəʊ/', '/jɔː/', '/ˈpɑːspɔːt/', '/æt/', '/ɡeɪt/'],
    fullIpa: '/pliːz ʃəʊ jɔː ˈpɑːspɔːt æt ɡeɪt/',
    viMeaning: 'Vui lòng xuất trình hộ chiếu tại cổng.',
  ),
  PronounceSentence(
    level: 'A2',
    topic: 'Sức khỏe',
    words: ['I', 'have', 'a', 'headache', 'and', 'fever'],
    ipa: ['/aɪ/', '/hæv/', '/ə/', '/ˈhedeɪk/', '/ænd/', '/ˈfiːvə/'],
    fullIpa: '/aɪ hæv ə ˈhedeɪk ænd ˈfiːvə/',
    viMeaning: 'Tôi bị đau đầu và sốt.',
  ),
  PronounceSentence(
    level: 'A2',
    topic: 'Công việc',
    words: ['We', 'have', 'a', 'team', 'meeting', 'tomorrow'],
    ipa: ['/wiː/', '/hæv/', '/ə/', '/tiːm/', '/ˈmiːtɪŋ/', '/təˈmɒrəʊ/'],
    fullIpa: '/wiː hæv ə tiːm ˈmiːtɪŋ təˈmɒrəʊ/',
    viMeaning: 'Chúng ta có cuộc họp nhóm vào ngày mai.',
  ),

  // ================================================================ Cấp B1 (6 câu)
  PronounceSentence(
    level: 'B1',
    topic: 'Phỏng vấn',
    words: ['I', 'enjoy', 'solving', 'complex', 'software', 'problems'],
    ipa: ['/aɪ/', '/ɪnˈdʒɔɪ/', '/ˈsɒlvɪŋ/', '/ˈkɒmpleks/', '/ˈsɒftweə/', '/ˈprɒbləmz/'],
    fullIpa: '/aɪ ɪnˈdʒɔɪ ˈsɒlvɪŋ ˈkɒmpleks ˈsɒftweə ˈprɒbləmz/',
    viMeaning: 'Tôi thích giải quyết các bài toán phần mềm phức tạp.',
  ),
  PronounceSentence(
    level: 'B1',
    topic: 'Học tập',
    words: ['Practising', 'every', 'day', 'improves', 'your', 'pronunciation'],
    ipa: ['/ˈpræktɪsɪŋ/', '/ˈevri/', '/deɪ/', '/ɪmˈpruːvz/', '/jɔː/', '/prəˌnʌnsiˈeɪʃn/'],
    fullIpa: '/ˈpræktɪsɪŋ ˈevri deɪ ɪmˈpruːvz jɔː prəˌnʌnsiˈeɪʃn/',
    viMeaning: 'Luyện tập mỗi ngày giúp cải thiện phát âm của bạn.',
  ),
  PronounceSentence(
    level: 'B1',
    topic: 'Dự án',
    words: ['We', 'finished', 'the', 'mobile', 'project', 'early'],
    ipa: ['/wiː/', '/ˈfɪnɪʃt/', '/ðə/', '/ˈməʊbaɪl/', '/ˈprɒdʒekt/', '/ˈɜːli/'],
    fullIpa: '/wiː ˈfɪnɪʃt ðə ˈməʊbaɪl ˈprɒdʒekt ˈɜːli/',
    viMeaning: 'Chúng tôi đã hoàn thành dự án di động sớm.',
  ),
  PronounceSentence(
    level: 'B1',
    topic: 'Thói quen',
    words: ['Regular', 'exercise', 'helps', 'reduce', 'daily', 'stress'],
    ipa: ['/ˈreɡjələ/', '/ˈeksəsaɪz/', '/helps/', '/rɪˈdjuːs/', '/ˈdeɪli/', '/stres/'],
    fullIpa: '/ˈreɡjələ ˈeksəsaɪz helps rɪˈdjuːs ˈdeɪli stres/',
    viMeaning: 'Tập thể dục đều đặn giúp giảm căng thẳng hằng ngày.',
  ),
  PronounceSentence(
    level: 'B1',
    topic: 'Du lịch',
    words: ['Our', 'international', 'flight', 'arrived', 'right', 'on', 'time'],
    ipa: ['/ˈaʊə/', '/ˌɪntəˈnæʃnəl/', '/flaɪt/', '/əˈraɪvd/', '/raɪt/', '/ɒn/', '/taɪm/'],
    fullIpa: '/ˈaʊə ˌɪntəˈnæʃnəl flaɪt əˈraɪvd raɪt ɒn taɪm/',
    viMeaning: 'Chuyến bay quốc tế của chúng tôi đã đến đúng giờ.',
  ),
  PronounceSentence(
    level: 'B1',
    topic: 'Giao tiếp',
    words: ['Could', 'you', 'please', 'explain', 'that', 'idea', 'again'],
    ipa: ['/kʊd/', '/juː/', '/pliːz/', '/ɪkˈspleɪn/', '/ðæt/', '/aɪˈdɪə/', '/əˈɡen/'],
    fullIpa: '/kʊd juː pliːz ɪkˈspleɪn ðæt aɪˈdɪə əˈɡen/',
    viMeaning: 'Bạn có thể vui lòng giải thích lại ý tưởng đó không?',
  ),
];

/// Lọc câu luyện phát âm theo cấp độ ('A1' | 'A2' | 'B1').
List<PronounceSentence> pronounceSentencesByLevel(String level) =>
    kPronounceSentences.where((s) => s.level == level).toList();
