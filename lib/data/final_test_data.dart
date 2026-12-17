import '../models/question.dart';

/// Bài kiểm tra cuối khoá: 20 câu MỚI (không trùng câu trong 8 bài học) bao phủ
/// cả 7 chủ đề: Hello, I am, Numbers, Colors, Family, Food, Café.
/// 5 trắc nghiệm, 5 điền chỗ trống, 4 nghe-gõ, 3 sắp xếp câu, 3 ghép từ.
/// Mỗi lượt làm, thứ tự câu được xáo trộn (xem TestScreen).
const finalTest = <Question>[
  // ---- Hello
  Question.choice('Someone says "How are you?" Which reply is best?',
      ['I am fine, thank you.', 'My name is Lan.', 'It is red.'],
      'I am fine, thank you.',
      save: [
        ['How are you?', 'bạn khỏe không?', '/haʊ ɑː juː/', 'Hello! How are you?']
      ]),
  Question.listenType('Type what you hear', 'Good evening', save: [
    ['Good evening', 'chào buổi tối', '/ɡʊd ˈiːvnɪŋ/', 'Good evening, everyone.']
  ]),

  // ---- I am
  Question.fill('Complete the sentence', 'They ___ students.',
      ['are', 'is', 'am'], 'are', save: [
    ['They are', 'họ là', '', 'They are students.']
  ]),
  Question.order('Put the words in order', 'Chị ấy là bác sĩ.',
      ['She', 'is', 'a', 'doctor'], save: [
    ['Doctor', 'bác sĩ', '/ˈdɒktə/', 'She is a doctor.']
  ]),
  Question.choice('Which sentence is correct?',
      ['He is my brother.', 'He am my brother.', 'He are my brother.'],
      'He is my brother.',
      save: [
        ['He is', 'anh ấy là', '', 'He is my brother.']
      ]),

  // ---- Numbers
  Question.match('Match the numbers', [
    ['Two', 'Hai'],
    ['Four', 'Bốn'],
    ['Eight', 'Tám'],
    ['Nine', 'Chín'],
  ]),
  Question.fill('Complete the sentence', 'I have ___ eyes.',
      ['two', 'five', 'ten'], 'two', save: [
    ['Two', 'số hai', '/tuː/', 'I have two eyes.']
  ]),
  Question.listenType('Type what you hear', 'I have five pens', save: [
    ['Five', 'số năm', '/faɪv/', 'I have five pens.']
  ]),

  // ---- Colors
  Question.choice('What color is snow?', ['White', 'Black', 'Green'], 'White',
      save: [
        ['White', 'màu trắng', '/waɪt/', 'Snow is white.']
      ]),
  Question.order('Put the words in order', 'Chiếc xe màu xanh dương.',
      ['The', 'car', 'is', 'blue'], save: [
    ['Blue', 'màu xanh dương', '/bluː/', 'The car is blue.']
  ]),
  Question.fill('Complete the sentence', 'The sun is ___.',
      ['yellow', 'black', 'purple'], 'yellow', save: [
    ['Yellow', 'màu vàng', '/ˈjeləʊ/', 'The sun is yellow.']
  ]),

  // ---- Family
  Question.choice("Who is your father's brother?",
      ['Uncle', 'Aunt', 'Grandfather'], 'Uncle', save: [
    ['Uncle', 'chú / bác / cậu', '/ˈʌŋkl/', 'My uncle lives in Da Nang.']
  ]),
  Question.match('Match the family words', [
    ['Grandmother', 'Bà'],
    ['Parents', 'Bố mẹ'],
    ['Sister', 'Chị / em gái'],
    ['Family', 'Gia đình'],
  ]),

  // ---- Food
  Question.fill('Complete the sentence', 'I drink ___ in the morning.',
      ['milk', 'bread', 'chicken'], 'milk', save: [
    ['Milk', 'sữa', '/mɪlk/', 'I drink milk every morning.']
  ]),
  Question.listenType('Type what you hear', 'I like chicken and rice', save: [
    ['Chicken', 'thịt gà', '/ˈtʃɪkɪn/', 'I like chicken and rice.']
  ]),

  // ---- Café
  Question.order('Put the words in order', 'Tôi muốn một ly trà.',
      ['I', 'would', 'like', 'a', 'tea'], save: [
    ['Tea', 'trà', '/tiː/', 'I would like a tea.']
  ]),
  Question.choice(
      'The waiter asks "Anything else?" You do not want more. What do you say?',
      ['No, that is all. Thank you.', 'Yes, I am a student.', 'It is blue.'],
      'No, that is all. Thank you.',
      save: [
        ['Anything else?', 'còn gì nữa không?', '', 'Anything else? No, that is all.']
      ]),
  Question.match('Match the café words', [
    ['Bill', 'Hóa đơn'],
    ['Sugar', 'Đường'],
    ['Tea', 'Trà'],
    ['Coffee', 'Cà phê'],
  ]),
  Question.fill('Complete the sentence', 'Can I have the ___, please?',
      ['bill', 'brother', 'blue'], 'bill', save: [
    ['Bill', 'hóa đơn', '/bɪl/', 'Can I have the bill, please?']
  ]),
  Question.listenType('Type what you hear', 'Can I have some water, please?',
      save: [
        ['Water', 'nước', '/ˈwɔːtə/', 'Can I have some water, please?']
      ]),
];


/// Mỗi mục tiêu thêm 10 câu MỚI về chủ đề riêng của lộ trình (không trùng câu trong
/// bài học): 4 trắc nghiệm, 3 điền chỗ trống, 1 ghép từ, 1 nghe-gõ, 1 sắp xếp câu.
const finalTestTravelExtra = <Question>[
  Question.choice('You want to know the cost of a ticket. What do you ask?',
      ['How much is a ticket?', 'Where is the ticket?', 'Who is the ticket?'],
      'How much is a ticket?'),
  Question.choice('Which place sells medicine?',
      ['A pharmacy', 'A museum', 'A restaurant'], 'A pharmacy',
      save: [
        ['Pharmacy', 'hiệu thuốc', '/ˈfɑːməsi/', 'The pharmacy is open.']
      ]),
  Question.choice('What does "Delayed" mean for a flight?',
      ['Bị trễ', 'Đã hạ cánh', 'Bị hủy'], 'Bị trễ',
      save: [
        ['Delayed', 'bị trễ', '/dɪˈleɪd/', 'My flight is delayed.']
      ]),
  Question.choice('At a hotel, who helps you when you arrive?',
      ['The receptionist', 'The pilot', 'The teacher'], 'The receptionist',
      save: [
        ['Receptionist', 'lễ tân', '/rɪˈsepʃənɪst/', 'Ask the receptionist.']
      ]),
  Question.fill('Complete the sentence', 'Excuse me, how do I get ___ the station?',
      ['to', 'in', 'of'], 'to'),
  Question.fill('Complete the sentence', 'We need a table ___ four people.',
      ['for', 'at', 'by'], 'for'),
  Question.fill('Complete the sentence', 'Can I pay ___ credit card?',
      ['by', 'of', 'on'], 'by'),
  Question.match('Match the words', [
    ['airport', 'sân bay'],
    ['hotel', 'khách sạn'],
    ['train', 'tàu hỏa'],
    ['luggage', 'hành lý'],
  ]),
  Question.listenType('Type what you hear', 'Where is the nearest bus stop'),
  Question.order('Put the words in order', 'Làm sao để tôi đến sân bay?',
      ['How', 'do', 'I', 'get', 'to', 'the', 'airport']),
];

const finalTestCareerExtra = <Question>[
  Question.choice('Which sentence is the most polite for an email?', [
    'I would be grateful for your reply.',
    'Reply now.',
    'You must answer me.'
  ], 'I would be grateful for your reply.'),
  Question.choice('What does "Promotion" mean at work?',
      ['Thăng chức', 'Nghỉ việc', 'Tăng ca'], 'Thăng chức',
      save: [
        ['Promotion', 'thăng chức', '/prəˈməʊʃn/', 'She got a promotion.']
      ]),
  Question.choice('In an interview, which answer shows experience?',
      ['I worked in sales for two years.', 'I like pizza.', 'It is Monday.'],
      'I worked in sales for two years.'),
  Question.choice('Which word means "giảm giá"?',
      ['Discount', 'Deadline', 'Document'], 'Discount',
      save: [
        ['Discount', 'giảm giá', '/ˈdɪskaʊnt/', 'We offer a discount.']
      ]),
  Question.fill('Complete the sentence', 'Let us schedule a meeting ___ Monday.',
      ['on', 'at', 'in'], 'on'),
  Question.fill('Complete the sentence', 'I look forward ___ hearing from you.',
      ['to', 'for', 'at'], 'to'),
  Question.fill('Complete the sentence', 'We need to meet the ___ this Friday.',
      ['deadline', 'menu', 'ticket'], 'deadline'),
  Question.match('Match the words', [
    ['boss', 'sếp'],
    ['office', 'văn phòng'],
    ['report', 'báo cáo'],
    ['team', 'nhóm'],
  ]),
  Question.listenType('Type what you hear', 'I will call you back later'),
  Question.order('Put the words in order', 'Xin vui lòng gửi tôi bản báo cáo.',
      ['Please', 'send', 'me', 'the', 'report']),
];

const finalTestSchoolExtra = <Question>[
  Question.choice('You do not understand the teacher. What do you say?', [
    'Could you repeat that, please?',
    'Give me homework.',
    'I am a teacher.'
  ], 'Could you repeat that, please?'),
  Question.choice('What does "Assignment" mean?',
      ['Bài tập được giao', 'Bài hát', 'Cuộc thi'], 'Bài tập được giao',
      save: [
        ['Assignment', 'bài tập được giao', '/əˈsaɪnmənt/', 'Finish the assignment.']
      ]),
  Question.choice('Which phrase means "kỳ nghỉ hè"?',
      ['Summer holiday', 'Summer exam', 'Summer class'], 'Summer holiday',
      save: [
        ['Summer holiday', 'kỳ nghỉ hè', '/ˈsʌmə ˈhɒlədeɪ/', 'I love the summer holiday.']
      ]),
  Question.choice('In an essay, where do you give your final opinion?',
      ['In the conclusion', 'In the title', 'In the date'], 'In the conclusion'),
  Question.fill('Complete the sentence', 'I am interested ___ science.',
      ['in', 'on', 'at'], 'in'),
  Question.fill('Complete the sentence', 'Please hand ___ your homework.',
      ['in', 'on', 'up'], 'in'),
  Question.fill('Complete the sentence', 'She studies ___ the library every day.',
      ['in', 'of', 'for'], 'in'),
  Question.match('Match the words', [
    ['student', 'học sinh'],
    ['lesson', 'bài học'],
    ['pencil', 'bút chì'],
    ['desk', 'bàn học'],
  ]),
  Question.listenType('Type what you hear', 'Do your best in the exam'),
  Question.order('Put the words in order', 'Cô giáo giao rất nhiều bài tập.',
      ['The', 'teacher', 'gives', 'a', 'lot', 'of', 'homework']),
];

/// Bài kiểm tra cuối khóa của một mục tiêu: 20 câu nền tảng + 10 câu riêng của lộ trình.
List<Question> finalTestFor(String goal) => [
      ...finalTest,
      ...switch (goal) {
        'Career' => finalTestCareerExtra,
        'School' => finalTestSchoolExtra,
        _ => finalTestTravelExtra,
      },
    ];
