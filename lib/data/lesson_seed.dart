import '../models/lesson.dart';
import '../models/question.dart';
import 'lesson_seed_tracks.dart';

/// Dữ liệu GỐC của các bài học (nạp vào SQLite lần đầu và dùng làm dự phòng khi chưa đọc được DB).
/// Ứng dụng đọc bài học qua `lessons` (lesson_data.dart) -> LessonRepository -> SQLite.
/// File này thuần Dart nên `tool/export_lessons.dart` có thể xuất ra JSON để nạp lên Firestore.
/// Ghi chú cũ: 8 bài học, tương ứng 8 nút trên lộ trình. Mỗi bài 8 câu, xen kẽ 5 dạng bài tập.
/// Toàn bộ kho bài: 30 bài gốc + 15 bài riêng theo mục tiêu (xem `lesson_seed_tracks.dart`).
/// Chỉ số trong kho này là id bài trong SQLite/Firestore; lộ trình từng mục tiêu xem `learning_tracks.dart`.
const seedLessons = [..._coreSeedLessons, ...trackSeedLessons];

const _coreSeedLessons = [
  // ---------------------------------------------------------------- 1
  Lesson('Hello!', [
    Question.choice('What does "Hello" mean?',
        ['Xin chào', 'Tạm biệt', 'Cảm ơn', 'Xin lỗi'], 'Xin chào',
        save: [['Hello', 'xin chào', '/həˈləʊ/', 'Hello! How are you?']]),
    Question.match('Match the words', [
      ['Hello', 'Xin chào'],
      ['Thank you', 'Cảm ơn'],
      ['Goodbye', 'Tạm biệt'],
      ['Sorry', 'Xin lỗi'],
    ]),
    Question.listenType('Type what you hear', 'Good morning', save: [
      ['Good morning', 'chào buổi sáng', '/ɡʊd ˈmɔːnɪŋ/', 'Good morning, teacher!']
    ]),
    Question.order('Put the words in order', 'Rất vui được gặp bạn.',
        ['Nice', 'to', 'meet', 'you'], save: [
      ['Nice to meet you', 'rất vui được gặp bạn', '/naɪs tə miːt juː/', 'Nice to meet you, Anna.']
    ]),
    Question.choice('How do you say "Cảm ơn" in English?',
        ['Thank you', 'Sorry', 'Goodbye'], 'Thank you', save: [
      ['Thank you', 'cảm ơn', '/θæŋk juː/', 'Thank you very much!']
    ]),
    Question.fill('Complete the sentence', '___ you very much!',
        ['Thank', 'Sorry', 'Hello'], 'Thank', save: [
      ['Thank you', 'cảm ơn', '/θæŋk juː/', 'Thank you very much!']
    ]),
    Question.listenType('Type what you hear', 'How are you?', save: [
      ['How are you?', 'bạn khỏe không?', '/haʊ ɑː juː/', 'Hello! How are you?']
    ]),
    Question.order('Put the words in order', 'Tạm biệt, hẹn gặp lại bạn.',
        ['Goodbye', 'see', 'you', 'later'], save: [
      ['Goodbye', 'tạm biệt', '/ˌɡʊdˈbaɪ/', 'Goodbye, see you later.']
    ]),
  ]),

  // ---------------------------------------------------------------- 2
  Lesson('I am…', [
    Question.fill('Complete the sentence', 'I ___ a student.',
        ['am', 'is', 'are'], 'am', save: [
      ['Student', 'học sinh', '/ˈstjuːdnt/', 'I am a student.']
    ]),
    Question.match('Match the words', [
      ['I am', 'Tôi là'],
      ['You are', 'Bạn là'],
      ['He is', 'Anh ấy là'],
      ['She is', 'Cô ấy là'],
    ]),
    Question.order('Put the words in order', 'Tôi là giáo viên.',
        ['I', 'am', 'a', 'teacher'], save: [
      ['Teacher', 'giáo viên', '/ˈtiːtʃə/', 'My mother is a teacher.']
    ]),
    Question.choice('What does "My name is Lan" mean?',
        ['Tên tôi là Lan', 'Tôi đến từ Lan', 'Lan là bạn tôi'], 'Tên tôi là Lan',
        save: [['My name is…', 'tên tôi là…', '', 'My name is Lan.']]),
    Question.listenType('Type what you hear', 'I am from Vietnam', save: [
      ['Vietnam', 'Việt Nam', '/ˌvjetˈnæm/', 'I am from Vietnam.']
    ]),
    Question.fill('Complete the sentence', 'He ___ a doctor.',
        ['is', 'am', 'are'], 'is', save: [
      ['Doctor', 'bác sĩ', '/ˈdɒktə/', 'He is a doctor.']
    ]),
    Question.choice('Which sentence is correct?',
        ['She is my friend.', 'She am my friend.', 'She are my friend.'],
        'She is my friend.', save: [
      ['She is', 'cô ấy là', '', 'She is my friend.']
    ]),
    Question.order('Put the words in order', 'Tôi đến từ Việt Nam.',
        ['I', 'am', 'from', 'Vietnam'], save: [
      ['Vietnam', 'Việt Nam', '/ˌvjetˈnæm/', 'I am from Vietnam.']
    ]),
  ]),

  // ---------------------------------------------------------------- 3
  Lesson('Numbers', [
    Question.match('Match the numbers', [
      ['One', 'Một'],
      ['Five', 'Năm'],
      ['Ten', 'Mười'],
      ['Twenty', 'Hai mươi'],
    ]),
    Question.choice('Which number is "seven"?', ['5', '6', '7', '8'], '7',
        save: [['Seven', 'số bảy', '/ˈsevn/', 'I have seven books.']]),
    Question.listenType('Type what you hear', 'I have two cats', save: [
      ['Two', 'số hai', '/tuː/', 'I have two cats.']
    ]),
    Question.fill('Complete the sentence', 'I have ___ brothers.',
        ['two', 'to', 'too'], 'two', save: [
      ['Two', 'số hai', '/tuː/', 'I have two brothers.']
    ]),
    Question.choice('What is "three plus two"?', ['Five', 'Four', 'Six'], 'Five',
        save: [['Five', 'số năm', '/faɪv/', 'I have five pens.']]),
    Question.order('Put the words in order', 'Tôi có ba cuốn sách.',
        ['I', 'have', 'three', 'books'], save: [
      ['Three', 'số ba', '/θriː/', 'I have three books.']
    ]),
    Question.listenType('Type what you hear', 'I have ten books', save: [
      ['Ten', 'số mười', '/ten/', 'I have ten books.']
    ]),
    Question.fill('Complete the sentence', 'There are ___ days in a week.',
        ['seven', 'five', 'ten'], 'seven', save: [
      ['Seven', 'số bảy', '/ˈsevn/', 'There are seven days in a week.']
    ]),
  ]),

  // ---------------------------------------------------------------- 4
  Lesson('Colors', [
    Question.match('Match the colors', [
      ['Red', 'Đỏ'],
      ['Blue', 'Xanh dương'],
      ['Green', 'Xanh lá'],
      ['Yellow', 'Vàng'],
    ]),
    Question.choice('What color is the sky on a sunny day?',
        ['Blue', 'Black', 'Pink'], 'Blue',
        save: [['Blue', 'màu xanh dương', '/bluː/', 'The sky is blue.']]),
    Question.order('Put the words in order', 'Chiếc áo sơ mi màu đỏ.',
        ['The', 'shirt', 'is', 'red'], save: [
      ['Red', 'màu đỏ', '/red/', 'The shirt is red.']
    ]),
    Question.listenType('Type what you hear', 'My favorite color is blue', save: [
      ['Favorite', 'yêu thích', '/ˈfeɪvərɪt/', 'Blue is my favorite color.']
    ]),
    Question.choice('What color is a banana?', ['Yellow', 'Purple', 'Black'],
        'Yellow', save: [
      ['Yellow', 'màu vàng', '/ˈjeləʊ/', 'A banana is yellow.']
    ]),
    Question.fill('Complete the sentence', 'Grass is ___.',
        ['green', 'red', 'white'], 'green', save: [
      ['Green', 'màu xanh lá', '/ɡriːn/', 'Grass is green.']
    ]),
    Question.listenType('Type what you hear', 'The car is black', save: [
      ['Black', 'màu đen', '/blæk/', 'The car is black.']
    ]),
    Question.order('Put the words in order', 'Con mèo màu trắng.',
        ['The', 'cat', 'is', 'white'], save: [
      ['White', 'màu trắng', '/waɪt/', 'The cat is white.']
    ]),
  ]),

  // ---------------------------------------------------------------- 5
  Lesson('Family', [
    Question.match('Match the family words', [
      ['Mother', 'Mẹ'],
      ['Father', 'Bố'],
      ['Sister', 'Chị / em gái'],
      ['Brother', 'Anh / em trai'],
    ]),
    Question.choice("Who is your mother's mother?",
        ['Grandmother', 'Aunt', 'Sister'], 'Grandmother', save: [
      ['Grandmother', 'bà', '/ˈɡrænmʌðə/', 'My grandmother lives in Hue.']
    ]),
    Question.fill('Complete the sentence', 'My father and mother are my ___.',
        ['parents', 'friends', 'teachers'], 'parents', save: [
      ['Parents', 'bố mẹ', '/ˈpeərənts/', 'My parents work in a school.']
    ]),
    Question.order('Put the words in order', 'Gia đình tôi có bốn người.',
        ['There', 'are', 'four', 'people', 'in', 'my', 'family'], save: [
      ['Family', 'gia đình', '/ˈfæməli/', 'There are four people in my family.']
    ]),
    Question.choice('What does "brother" mean?',
        ['Anh / em trai', 'Chị / em gái', 'Bố'], 'Anh / em trai', save: [
      ['Brother', 'anh / em trai', '/ˈbrʌðə/', 'My brother is ten years old.']
    ]),
    Question.listenType('Type what you hear', 'My sister is a student', save: [
      ['Sister', 'chị / em gái', '/ˈsɪstə/', 'My sister is a student.']
    ]),
    Question.fill('Complete the sentence', "My mother's father is my ___.",
        ['grandfather', 'uncle', 'brother'], 'grandfather', save: [
      ['Grandfather', 'ông', '/ˈɡrænfɑːðə/', 'My grandfather is seventy.']
    ]),
    Question.order('Put the words in order', 'Bố tôi là bác sĩ.',
        ['My', 'father', 'is', 'a', 'doctor'], save: [
      ['Father', 'bố', '/ˈfɑːðə/', 'My father is a doctor.']
    ]),
  ]),

  // ---------------------------------------------------------------- 6
  Lesson('Food', [
    Question.match('Match the food words', [
      ['Rice', 'Cơm'],
      ['Bread', 'Bánh mì'],
      ['Water', 'Nước'],
      ['Chicken', 'Thịt gà'],
    ]),
    Question.choice('Which one is a fruit?', ['Apple', 'Rice', 'Bread'], 'Apple',
        save: [['Apple', 'quả táo', '/ˈæpl/', 'I eat an apple every day.']]),
    Question.fill('Complete the sentence', 'I would like a glass of ___.',
        ['water', 'bread', 'rice'], 'water', save: [
      ['Water', 'nước', '/ˈwɔːtə/', 'I would like a glass of water.']
    ]),
    Question.listenType('Type what you hear', 'I am hungry', save: [
      ['Hungry', 'đói', '/ˈhʌŋɡri/', 'I am hungry. Let us eat!']
    ]),
    Question.order('Put the words in order', 'Tôi thích ăn cơm.',
        ['I', 'like', 'rice'], save: [
      ['Rice', 'cơm', '/raɪs/', 'I like rice.']
    ]),
    Question.choice('Which one do you drink?', ['Milk', 'Bread', 'Chicken'], 'Milk',
        save: [['Milk', 'sữa', '/mɪlk/', 'I drink milk every morning.']]),
    Question.fill('Complete the sentence', 'I eat ___ with butter.',
        ['bread', 'water', 'milk'], 'bread', save: [
      ['Bread', 'bánh mì', '/bred/', 'I eat bread with butter.']
    ]),
    Question.listenType('Type what you hear', 'The chicken is delicious', save: [
      ['Delicious', 'ngon', '/dɪˈlɪʃəs/', 'The chicken is delicious.']
    ]),
  ]),

  // ---------------------------------------------------------------- 7
  Lesson('Café', [
    Question.choice('How do you politely order a coffee?',
        ['I would like a coffee, please.', 'Give coffee.', 'Coffee now!'],
        'I would like a coffee, please.', save: [
      ['I would like…', 'tôi muốn…', '', 'I would like a coffee, please.']
    ]),
    Question.match('Match the drinks and extras', [
      ['Coffee', 'Cà phê'],
      ['Tea', 'Trà'],
      ['Milk', 'Sữa'],
      ['Sugar', 'Đường'],
    ]),
    Question.order('Put the words in order', 'Tôi muốn một ly cà phê.',
        ['I', 'would', 'like', 'a', 'coffee'], save: [
      ['Coffee', 'cà phê', '/ˈkɒfi/', 'I would like a coffee.']
    ]),
    Question.fill('Complete the sentence', 'How ___ is it?',
        ['much', 'many', 'long'], 'much', save: [
      ['How much', 'bao nhiêu (giá)', '', 'How much is it?']
    ]),
    Question.listenType('Type what you hear', 'Can I have the bill, please?',
        save: [['Bill', 'hóa đơn', '/bɪl/', 'Can I have the bill, please?']]),
    Question.choice('The waiter says "Here you are." What does it mean?',
        ['Của bạn đây', 'Bạn đang ở đâu', 'Tạm biệt'], 'Của bạn đây', save: [
      ['Here you are', 'của bạn đây', '', 'Here you are. Enjoy your coffee!']
    ]),
    Question.fill('Complete the sentence', 'Can I have a cup of ___, please?',
        ['tea', 'chair', 'shoes'], 'tea', save: [
      ['Tea', 'trà', '/tiː/', 'Can I have a cup of tea, please?']
    ]),
    Question.listenType('Type what you hear', 'One coffee with milk, please',
        save: [['With milk', 'với sữa', '', 'One coffee with milk, please.']]),
  ]),

  // ---------------------------------------------------------------- 8
  Lesson('Checkpoint', [
    Question.match('Match the words', [
      ['Hello', 'Xin chào'],
      ['Mother', 'Mẹ'],
      ['Water', 'Nước'],
      ['Blue', 'Xanh dương'],
    ]),
    Question.order('Put the words in order', 'Tôi là học sinh.',
        ['I', 'am', 'a', 'student'], save: [
      ['Student', 'học sinh', '/ˈstjuːdnt/', 'I am a student.']
    ]),
    Question.listenType('Type what you hear', 'Nice to meet you', save: [
      ['Nice to meet you', 'rất vui được gặp bạn', '/naɪs tə miːt juː/', 'Nice to meet you, Anna.']
    ]),
    Question.fill('Complete the sentence', 'She ___ my sister.',
        ['is', 'am', 'are'], 'is'),
    Question.choice('Which reply fits "Nice to meet you"?',
        ['Nice to meet you too!', 'I am fine, bye.', 'It is Monday.'],
        'Nice to meet you too!'),
    Question.choice('Which word is a family member?',
        ['Sister', 'Water', 'Yellow'], 'Sister', save: [
      ['Sister', 'chị / em gái', '/ˈsɪstə/', 'My sister is a student.']
    ]),
    Question.fill('Complete the sentence', 'I would like a cup of ___.',
        ['coffee', 'red', 'brother'], 'coffee', save: [
      ['Coffee', 'cà phê', '/ˈkɒfi/', 'I would like a coffee.']
    ]),
    Question.order('Put the words in order', 'Cô ấy muốn một cốc nước.',
        ['She', 'wants', 'a', 'glass', 'of', 'water'], save: [
      ['Water', 'nước', '/ˈwɔːtə/', 'She wants a glass of water.']
    ]),
  ]),

  // ================================================================ PHẦN 2 (A1+)
  // ---------------------------------------------------------------- 9
  Lesson('Daily Routine', [
    Question.match('Match the daily actions', [
      ['Wake up', 'Thức dậy'],
      ['Brush teeth', 'Đánh răng'],
      ['Have breakfast', 'Ăn sáng'],
      ['Go to sleep', 'Đi ngủ'],
    ]),
    Question.choice('What do you usually do first in the morning?',
        ['Wake up', 'Go to sleep', 'Have dinner'], 'Wake up', save: [
      ['Wake up', 'thức dậy', '/weɪk ʌp/', 'I wake up at six every day.']
    ]),
    Question.fill('Complete the sentence', 'I ___ breakfast at seven.',
        ['have', 'walk', 'sleep'], 'have', save: [
      ['Breakfast', 'bữa sáng', '/ˈbrekfəst/', 'I have breakfast at seven.']
    ]),
    Question.listenType('Type what you hear', 'I brush my teeth every morning',
        save: [
          ['Brush teeth', 'đánh răng', '/brʌʃ tiːθ/', 'I brush my teeth every morning.']
        ]),
    Question.order('Put the words in order', 'Tôi đi học bằng xe buýt.',
        ['I', 'go', 'to', 'school', 'by', 'bus'], save: [
      ['Bus', 'xe buýt', '/bʌs/', 'I go to school by bus.']
    ]),
    Question.choice('Which meal do you eat at noon?',
        ['Lunch', 'Breakfast', 'Dinner'], 'Lunch', save: [
      ['Lunch', 'bữa trưa', '/lʌntʃ/', 'We eat lunch at twelve.']
    ]),
    Question.fill('Complete the sentence', 'She ___ a shower before bed.',
        ['takes', 'eats', 'reads'], 'takes', save: [
      ['Shower', 'tắm vòi sen', '/ˈʃaʊə/', 'She takes a shower before bed.']
    ]),
    Question.listenType('Type what you hear', 'I do my homework in the evening',
        save: [
          ['Homework', 'bài tập về nhà', '/ˈhəʊmwɜːk/', 'I do my homework in the evening.']
        ]),
  ]),

  // ---------------------------------------------------------------- 10
  Lesson('Time & Days', [
    Question.match('Match the days of the week', [
      ['Monday', 'Thứ Hai'],
      ['Wednesday', 'Thứ Tư'],
      ['Friday', 'Thứ Sáu'],
      ['Sunday', 'Chủ Nhật'],
    ]),
    Question.choice('Which day comes right after Monday?',
        ['Tuesday', 'Thursday', 'Saturday'], 'Tuesday', save: [
      ['Tuesday', 'thứ Ba', '/ˈtjuːzdeɪ/', 'Our class is on Tuesday.']
    ]),
    Question.fill('Complete the sentence', 'The meeting starts ___ nine o’clock.',
        ['at', 'in', 'on'], 'at', save: [
      ['O’clock', 'giờ đúng', '/əˈklɒk/', 'The meeting starts at nine o’clock.']
    ]),
    Question.listenType('Type what you hear', 'What time is it now?', save: [
      ['What time', 'mấy giờ', '/wɒt taɪm/', 'Excuse me, what time is it now?']
    ]),
    Question.order('Put the words in order', 'Hôm nay là thứ Sáu.',
        ['Today', 'is', 'Friday'], save: [
      ['Today', 'hôm nay', '/təˈdeɪ/', 'Today is Friday.']
    ]),
    Question.choice('How many minutes are in one hour?',
        ['Sixty', 'Thirty', 'Twelve'], 'Sixty', save: [
      ['Hour', 'giờ đồng hồ', '/ˈaʊə/', 'There are sixty minutes in an hour.']
    ]),
    Question.fill('Complete the sentence', 'We relax on the ___.',
        ['weekend', 'minute', 'clock'], 'weekend', save: [
      ['Weekend', 'cuối tuần', '/ˌwiːkˈend/', 'We relax on the weekend.']
    ]),
    Question.order('Put the words in order', 'Ngày mai là thứ Bảy.',
        ['Tomorrow', 'is', 'Saturday'], save: [
      ['Tomorrow', 'ngày mai', '/təˈmɒrəʊ/', 'Tomorrow is Saturday.']
    ]),
  ]),

  // ---------------------------------------------------------------- 11
  Lesson('Weather & Seasons', [
    Question.match('Match the weather words', [
      ['Sunny', 'Nắng'],
      ['Rainy', 'Mưa'],
      ['Windy', 'Có gió'],
      ['Cloudy', 'Nhiều mây'],
    ]),
    Question.choice('Which season is usually the hottest?',
        ['Summer', 'Winter', 'Autumn'], 'Summer', save: [
      ['Summer', 'mùa hè', '/ˈsʌmə/', 'Summer is very hot in Vietnam.']
    ]),
    Question.fill('Complete the sentence', 'Bring an ___ because it is raining.',
        ['umbrella', 'apple', 'eraser'], 'umbrella', save: [
      ['Umbrella', 'cái ô / dù', '/ʌmˈbrelə/', 'Bring an umbrella when it rains.']
    ]),
    Question.listenType('Type what you hear', 'It is warm and sunny today', save: [
      ['Sunny', 'có nắng', '/ˈsʌni/', 'It is warm and sunny today.']
    ]),
    Question.order('Put the words in order', 'Mùa đông ở đây rất lạnh.',
        ['Winter', 'is', 'very', 'cold', 'here'], save: [
      ['Winter', 'mùa đông', '/ˈwɪntə/', 'Winter is very cold here.']
    ]),
    Question.choice('In which season do flowers usually bloom?',
        ['Spring', 'Winter', 'Midnight'], 'Spring', save: [
      ['Spring', 'mùa xuân', '/sprɪŋ/', 'Flowers bloom in spring.']
    ]),
    Question.fill('Complete the sentence', 'The sky is full of dark ___.',
        ['clouds', 'shoes', 'tables'], 'clouds', save: [
      ['Cloud', 'đám mây', '/klaʊd/', 'The sky is full of dark clouds.']
    ]),
    Question.listenType('Type what you hear', 'What is the weather like?', save: [
      ['Weather', 'thời tiết', '/ˈweðə/', 'What is the weather like today?']
    ]),
  ]),

  // ---------------------------------------------------------------- 12
  Lesson('Shopping & Prices', [
    Question.match('Match the shopping words', [
      ['Price', 'Giá cả'],
      ['Discount', 'Giảm giá'],
      ['Receipt', 'Biên lai'],
      ['Cash', 'Tiền mặt'],
    ]),
    Question.choice('How do you ask the price of a jacket?',
        ['How much is this jacket?', 'Who is this jacket?', 'Where am I?'],
        'How much is this jacket?', save: [
      ['Jacket', 'áo khoác', '/ˈdʒækɪt/', 'How much is this jacket?']
    ]),
    Question.fill('Complete the sentence', 'Can I ___ this shirt on?',
        ['try', 'drink', 'read'], 'try', save: [
      ['Try on', 'thử đồ', '/traɪ ɒn/', 'Can I try this shirt on?']
    ]),
    Question.listenType('Type what you hear', 'Do you accept credit cards?',
        save: [
          ['Credit card', 'thẻ tín dụng', '/ˈkredɪt kɑːd/', 'Do you accept credit cards?']
        ]),
    Question.order('Put the words in order', 'Chiếc túi này quá đắt.',
        ['This', 'bag', 'is', 'too', 'expensive'], save: [
      ['Expensive', 'đắt tiền', '/ɪkˈspensɪv/', 'This bag is too expensive.']
    ]),
    Question.choice('What is the opposite of "expensive"?',
        ['Cheap', 'Heavy', 'Loud'], 'Cheap', save: [
      ['Cheap', 'rẻ', '/tʃiːp/', 'These shoes are very cheap.']
    ]),
    Question.fill('Complete the sentence', 'Do you have a larger ___?',
        ['size', 'weather', 'season'], 'size', save: [
      ['Size', 'kích cỡ', '/saɪz/', 'Do you have a larger size?']
    ]),
    Question.order('Put the words in order', 'Tôi sẽ thanh toán bằng tiền mặt.',
        ['I', 'will', 'pay', 'in', 'cash'], save: [
      ['Cash', 'tiền mặt', '/kæʃ/', 'I will pay in cash.']
    ]),
  ]),

  // ================================================================ PHẦN 3 (A2)
  // ---------------------------------------------------------------- 13
  Lesson('Directions & Places', [
    Question.match('Match the places and directions', [
      ['Turn left', 'Rẽ trái'],
      ['Turn right', 'Rẽ phải'],
      ['Go straight', 'Đi thẳng'],
      ['Pharmacy', 'Hiệu thuốc'],
    ]),
    Question.choice('Where do you go to borrow books?',
        ['Library', 'Bakery', 'Airport'], 'Library', save: [
      ['Library', 'thư viện', '/ˈlaɪbrəri/', 'The library is next to the park.']
    ]),
    Question.fill('Complete the sentence', 'The bank is ___ to the post office.',
        ['next', 'under', 'during'], 'next', save: [
      ['Next to', 'bên cạnh', '/nekst tuː/', 'The bank is next to the post office.']
    ]),
    Question.listenType('Type what you hear', 'Go straight and turn left', save: [
      ['Go straight', 'đi thẳng', '/ɡəʊ streɪt/', 'Go straight and turn left.']
    ]),
    Question.order('Put the words in order', 'Nhà ga ở đâu vậy?',
        ['Where', 'is', 'the', 'train', 'station'], save: [
      ['Station', 'nhà ga', '/ˈsteɪʃn/', 'Where is the train station?']
    ]),
    Question.choice('What does "across from" mean?',
        ['Đối diện', 'Ở đằng sau', 'Ở bên trong'], 'Đối diện', save: [
      ['Across from', 'đối diện', '/əˈkrɒs frɒm/', 'The café is across from the bank.']
    ]),
    Question.fill('Complete the sentence', 'Cross the street at the traffic ___.',
        ['lights', 'seasons', 'receipts'], 'lights', save: [
      ['Traffic lights', 'đèn giao thông', '/ˈtræfɪk laɪts/', 'Stop at the red traffic lights.']
    ]),
    Question.order('Put the words in order', 'Bệnh viện nằm ở góc đường.',
        ['The', 'hospital', 'is', 'on', 'the', 'corner'], save: [
      ['Corner', 'góc đường', '/ˈkɔːnə/', 'The hospital is on the corner.']
    ]),
  ]),

  // ---------------------------------------------------------------- 14
  Lesson('At the Airport & Hotel', [
    Question.match('Match the travel words', [
      ['Passport', 'Hộ chiếu'],
      ['Boarding pass', 'Thẻ lên máy bay'],
      ['Luggage', 'Hành lý'],
      ['Reservation', 'Đặt phòng / chỗ'],
    ]),
    Question.choice('What document do you need for an international flight?',
        ['Passport', 'Menu', 'Notebook'], 'Passport', save: [
      ['Passport', 'hộ chiếu', '/ˈpɑːspɔːt/', 'Please show your passport at the gate.']
    ]),
    Question.fill('Complete the sentence', 'I have a room ___ under Nguyen.',
        ['reservation', 'umbrella', 'breakfast'], 'reservation', save: [
      ['Reservation', 'sự đặt chỗ', '/ˌrezəˈveɪʃn/', 'I have a hotel reservation.']
    ]),
    Question.listenType('Type what you hear', 'Where is gate twelve?', save: [
      ['Gate', 'cổng lên máy bay', '/ɡeɪt/', 'Our flight leaves from gate twelve.']
    ]),
    Question.order('Put the words in order', 'Chuyến bay bị trễ một giờ.',
        ['The', 'flight', 'is', 'delayed', 'one', 'hour'], save: [
      ['Delayed', 'bị trễ / hoãn', '/dɪˈleɪd/', 'The flight is delayed one hour.']
    ]),
    Question.choice('What do you do when you arrive at a hotel?',
        ['Check in', 'Turn off', 'Wake up'], 'Check in', save: [
      ['Check in', 'làm thủ tục nhận phòng', '/tʃek ɪn/', 'We can check in at two PM.']
    ]),
    Question.fill('Complete the sentence', 'Is free Wi-Fi ___ in the room?',
        ['included', 'rainy', 'hungry'], 'included', save: [
      ['Included', 'đã bao gồm', '/ɪnˈkluːdɪd/', 'Breakfast is included in the price.']
    ]),
    Question.order('Put the words in order', 'Tôi muốn đặt một phòng đơn.',
        ['I', 'would', 'like', 'a', 'single', 'room'], save: [
      ['Single room', 'phòng đơn', '/ˈsɪŋɡl ruːm/', 'I would like a single room, please.']
    ]),
  ]),

  // ---------------------------------------------------------------- 15
  Lesson('Jobs & Office', [
    Question.match('Match the jobs and workplace words', [
      ['Engineer', 'Kỹ sư'],
      ['Manager', 'Quản lý'],
      ['Colleague', 'Đồng nghiệp'],
      ['Deadline', 'Hạn chót'],
    ]),
    Question.choice('Who designs and builds software applications?',
        ['Software developer', 'Chef', 'Pilot'], 'Software developer', save: [
      ['Developer', 'lập trình viên', '/dɪˈveləpə/', 'She works as a mobile developer.']
    ]),
    Question.fill('Complete the sentence', 'Please send me the report by ___.',
        ['email', 'spoon', 'pillow'], 'email', save: [
      ['Report', 'báo cáo', '/rɪˈpɔːt/', 'Please send me the report by email.']
    ]),
    Question.listenType('Type what you hear', 'We have a team meeting at ten',
        save: [
          ['Meeting', 'cuộc họp', '/ˈmiːtɪŋ/', 'We have a team meeting at ten.']
        ]),
    Question.order('Put the words in order', 'Tôi làm việc tại một công ty công nghệ.',
        ['I', 'work', 'at', 'a', 'tech', 'company'], save: [
      ['Company', 'công ty', '/ˈkʌmpəni/', 'I work at a tech company.']
    ]),
    Question.choice('What does "colleague" mean?',
        ['Đồng nghiệp', 'Khách hàng', 'Hàng xóm'], 'Đồng nghiệp', save: [
      ['Colleague', 'đồng nghiệp', '/ˈkɒliːɡ/', 'My colleagues are very helpful.']
    ]),
    Question.fill('Complete the sentence', 'Let us finish this project before the ___.',
        ['deadline', 'weather', 'weekend'], 'deadline', save: [
      ['Deadline', 'hạn chót', '/ˈdedlaɪn/', 'We finished before the deadline.']
    ]),
    Question.order('Put the words in order', 'Anh ấy là một kỹ sư giỏi.',
        ['He', 'is', 'a', 'great', 'engineer'], save: [
      ['Engineer', 'kỹ sư', '/ˌendʒɪˈnɪə/', 'He is a great engineer.']
    ]),
  ]),

  // ---------------------------------------------------------------- 16
  Lesson('Health & Emotions', [
    Question.match('Match the health and feeling words', [
      ['Headache', 'Đau đầu'],
      ['Fever', 'Sốt'],
      ['Medicine', 'Thuốc'],
      ['Excited', 'Hào hứng'],
    ]),
    Question.choice('Who should you visit when you have a high fever?',
        ['A doctor', 'A waiter', 'A driver'], 'A doctor', save: [
      ['Fever', 'cơn sốt', '/ˈfiːvə/', 'Drink water and rest if you have a fever.']
    ]),
    Question.fill('Complete the sentence', 'Take this ___ twice a day after meals.',
        ['medicine', 'passport', 'receipt'], 'medicine', save: [
      ['Medicine', 'thuốc', '/ˈmedsn/', 'Take this medicine twice a day.']
    ]),
    Question.listenType('Type what you hear', 'I have a terrible headache', save: [
      ['Headache', 'đau đầu', '/ˈhedeɪk/', 'I have a terrible headache today.']
    ]),
    Question.order('Put the words in order', 'Bạn nên uống nhiều nước.',
        ['You', 'should', 'drink', 'plenty', 'of', 'water'], save: [
      ['Should', 'nên', '/ʃʊd/', 'You should drink plenty of water.']
    ]),
    Question.choice('How do you feel right before a big presentation?',
        ['Nervous', 'Rainy', 'Cheap'], 'Nervous', save: [
      ['Nervous', 'lo lắng / hồi hộp', '/ˈnɜːvəs/', 'Do not feel nervous before speaking.']
    ]),
    Question.fill('Complete the sentence', 'Regular ___ keeps your body healthy.',
        ['exercise', 'luggage', 'traffic'], 'exercise', save: [
      ['Exercise', 'tập thể dục', '/ˈeksəsaɪz/', 'Regular exercise keeps you healthy.']
    ]),
    Question.order('Put the words in order', 'Hôm nay tôi cảm thấy rất khỏe.',
        ['I', 'feel', 'very', 'healthy', 'today'], save: [
      ['Healthy', 'khỏe mạnh', '/ˈhelθi/', 'I feel very healthy today.']
    ]),
  ]),
  Lesson('Hobbies', [
    Question.choice('What does "Painting" mean?', ['Vẽ tranh', 'Bơi lội', 'Nấu ăn'], 'Vẽ tranh',
        save: [['Painting', 'vẽ tranh', '/ˈpeɪntɪŋ/', 'I love painting.']]),
    Question.choice('What does "Gardening" mean?', ['Làm vườn', 'Câu cá', 'Ca hát'], 'Làm vườn',
        save: [['Gardening', 'làm vườn', '/ˈɡɑːdnɪŋ/', 'Gardening is relaxing.']]),
    Question.match('Match the words', [['swim', 'bơi'], ['draw', 'vẽ'], ['sing', 'hát'], ['dance', 'nhảy múa']]),
    Question.listenType('Type what you hear', 'I enjoy taking photos'),
    Question.listenType('Type what you hear', 'She plays the guitar'),
    Question.order('Put the words in order', 'Tôi thích đọc truyện tranh.', ['I', 'like', 'reading', 'comics']),
    Question.order('Put the words in order', 'Anh ấy chơi cờ vào Chủ nhật.', ['He', 'plays', 'chess', 'on', 'Sundays']),
    Question.fill('Complete the sentence', 'My hobby is ___ stamps.', ['collecting', 'sleeping', 'raining'], 'collecting'),
  ]),
  Lesson('At School', [
    Question.choice('What does "Homework" mean?', ['Bài tập về nhà', 'Sân trường', 'Thời khóa biểu'], 'Bài tập về nhà',
        save: [['Homework', 'bài tập về nhà', '/ˈhəʊmwɜːk/', 'I do my homework.']]),
    Question.choice('What does "Library" mean?', ['Thư viện', 'Căng tin', 'Phòng thí nghiệm'], 'Thư viện',
        save: [['Library', 'thư viện', '/ˈlaɪbrəri/', 'The library is quiet.']]),
    Question.match('Match the words', [['pencil', 'bút chì'], ['ruler', 'thước kẻ'], ['eraser', 'cục tẩy'], ['notebook', 'vở']]),
    Question.listenType('Type what you hear', 'May I borrow your pen'),
    Question.listenType('Type what you hear', 'The class starts at seven'),
    Question.order('Put the words in order', 'Cô giáo của chúng tôi rất tốt bụng.', ['Our', 'teacher', 'is', 'very', 'kind']),
    Question.order('Put the words in order', 'Tôi có bài kiểm tra vào ngày mai.', ['I', 'have', 'a', 'test', 'tomorrow']),
    Question.fill('Complete the sentence', 'Please open your ___ to page ten.', ['book', 'chair', 'window'], 'book'),
  ]),
  Lesson('Transport', [
    Question.choice('What does "Motorbike" mean?', ['Xe máy', 'Xe đạp', 'Tàu hỏa'], 'Xe máy',
        save: [['Motorbike', 'xe máy', '/ˈməʊtəbaɪk/', 'He rides a motorbike.']]),
    Question.choice('What does "Ferry" mean?', ['Phà', 'Máy bay', 'Xe buýt'], 'Phà',
        save: [['Ferry', 'phà', '/ˈferi/', 'We take the ferry.']]),
    Question.match('Match the words', [['bus', 'xe buýt'], ['train', 'tàu hỏa'], ['plane', 'máy bay'], ['bicycle', 'xe đạp']]),
    Question.listenType('Type what you hear', 'Where is the bus stop'),
    Question.listenType('Type what you hear', 'The train is late'),
    Question.order('Put the words in order', 'Tôi đi bộ đến trường.', ['I', 'walk', 'to', 'school']),
    Question.order('Put the words in order', 'Chúng tôi bắt taxi ra sân bay.', ['We', 'take', 'a', 'taxi', 'to', 'the', 'airport']),
    Question.fill('Complete the sentence', 'You must wear a ___ on a motorbike.', ['helmet', 'blanket', 'spoon'], 'helmet'),
  ]),
  Lesson('Yesterday', [
    Question.choice('What does "Visited" mean?', ['Đã thăm', 'Đã mua', 'Đã nấu'], 'Đã thăm',
        save: [['Visited', 'đã thăm', '/ˈvɪzɪtɪd/', 'I visited my uncle.']]),
    Question.choice('What does "Bought" mean?', ['Đã mua', 'Đã thấy', 'Đã viết'], 'Đã mua',
        save: [['Bought', 'đã mua', '/bɔːt/', 'She bought a hat.']]),
    Question.match('Match the words', [['go', 'went'], ['eat', 'ate'], ['see', 'saw'], ['have', 'had']]),
    Question.listenType('Type what you hear', 'I watched a movie last night'),
    Question.listenType('Type what you hear', 'We played football yesterday'),
    Question.order('Put the words in order', 'Hôm qua tôi đã ở nhà.', ['I', 'stayed', 'at', 'home', 'yesterday']),
    Question.order('Put the words in order', 'Cô ấy đã nấu bữa tối.', ['She', 'cooked', 'dinner']),
    Question.fill('Complete the sentence', 'I ___ to the market yesterday.', ['went', 'go', 'going'], 'went'),
  ]),
  Lesson('Making Plans', [
    Question.choice('What does "Appointment" mean?', ['Cuộc hẹn', 'Món quà', 'Kỳ nghỉ'], 'Cuộc hẹn',
        save: [['Appointment', 'cuộc hẹn', '/əˈpɔɪntmənt/', 'I have an appointment.']]),
    Question.choice('What does "Invite" mean?', ['Mời', 'Từ chối', 'Chờ đợi'], 'Mời',
        save: [['Invite', 'mời', '/ɪnˈvaɪt/', 'Let us invite Nam.']]),
    Question.match('Match the words', [['tonight', 'tối nay'], ['tomorrow', 'ngày mai'], ['weekend', 'cuối tuần'], ['later', 'lát nữa']]),
    Question.listenType('Type what you hear', 'Are you free on Friday'),
    Question.listenType('Type what you hear', 'Let us meet at six'),
    Question.order('Put the words in order', 'Tôi sẽ đi xem phim.', ['I', 'am', 'going', 'to', 'see', 'a', 'film']),
    Question.order('Put the words in order', 'Bạn muốn đi cùng không?', ['Do', 'you', 'want', 'to', 'come']),
    Question.fill('Complete the sentence', 'Would you like ___ join us?', ['to', 'at', 'of'], 'to'),
  ]),
  Lesson('Cooking', [
    Question.choice('What does "Recipe" mean?', ['Công thức nấu ăn', 'Hóa đơn', 'Thực đơn'], 'Công thức nấu ăn',
        save: [['Recipe', 'công thức nấu ăn', '/ˈresəpi/', 'This recipe is easy.']]),
    Question.choice('What does "Boil" mean?', ['Luộc', 'Chiên', 'Nướng'], 'Luộc',
        save: [['Boil', 'luộc', '/bɔɪl/', 'Boil two eggs.']]),
    Question.match('Match the words', [['salt', 'muối'], ['sugar', 'đường'], ['pepper', 'tiêu'], ['oil', 'dầu ăn']]),
    Question.listenType('Type what you hear', 'Cut the onion first'),
    Question.listenType('Type what you hear', 'The soup is too salty'),
    Question.order('Put the words in order', 'Mẹ tôi nấu ăn rất ngon.', ['My', 'mother', 'cooks', 'very', 'well']),
    Question.order('Put the words in order', 'Chúng ta cần một ít gạo.', ['We', 'need', 'some', 'rice']),
    Question.fill('Complete the sentence', 'There is not ___ milk in the fridge.', ['much', 'many', 'few'], 'much'),
  ]),
  Lesson('Holidays', [
    Question.choice('What does "Sightseeing" mean?', ['Tham quan', 'Mua sắm', 'Cắm trại'], 'Tham quan',
        save: [['Sightseeing', 'tham quan', '/ˈsaɪtsiːɪŋ/', 'We went sightseeing.']]),
    Question.choice('What does "Souvenir" mean?', ['Quà lưu niệm', 'Hành lý', 'Vé'], 'Quà lưu niệm',
        save: [['Souvenir', 'quà lưu niệm', '/ˌsuːvəˈnɪə/', 'I bought a souvenir.']]),
    Question.match('Match the words', [['beach', 'bãi biển'], ['island', 'hòn đảo'], ['mountain', 'ngọn núi'], ['museum', 'bảo tàng']]),
    Question.listenType('Type what you hear', 'We had a wonderful trip'),
    Question.listenType('Type what you hear', 'Did you take any photos'),
    Question.order('Put the words in order', 'Chúng tôi ở lại ba đêm.', ['We', 'stayed', 'for', 'three', 'nights']),
    Question.order('Put the words in order', 'Thời tiết hôm đó rất đẹp.', ['The', 'weather', 'was', 'lovely']),
    Question.fill('Complete the sentence', 'Where ___ you go last summer?', ['did', 'do', 'are'], 'did'),
  ]),
  Lesson('Technology', [
    Question.choice('What does "Charger" mean?', ['Bộ sạc', 'Tai nghe', 'Bàn phím'], 'Bộ sạc',
        save: [['Charger', 'bộ sạc', '/ˈtʃɑːdʒə/', 'Where is my charger?']]),
    Question.choice('What does "Download" mean?', ['Tải xuống', 'Xóa', 'Gửi'], 'Tải xuống',
        save: [['Download', 'tải xuống', '/ˌdaʊnˈləʊd/', 'Download the app.']]),
    Question.match('Match the words', [['screen', 'màn hình'], ['password', 'mật khẩu'], ['keyboard', 'bàn phím'], ['battery', 'pin']]),
    Question.listenType('Type what you hear', 'My phone is out of power'),
    Question.listenType('Type what you hear', 'Please check your email'),
    Question.order('Put the words in order', 'Tôi quên mật khẩu rồi.', ['I', 'forgot', 'my', 'password']),
    Question.order('Put the words in order', 'Mạng hôm nay rất chậm.', ['The', 'internet', 'is', 'slow', 'today']),
    Question.fill('Complete the sentence', 'Can you turn ___ the computer?', ['on', 'at', 'of'], 'on'),
  ]),
  Lesson('Sports', [
    Question.choice('What does "Match" mean?', ['Trận đấu', 'Sân vận động', 'Huấn luyện viên'], 'Trận đấu',
        save: [['Match', 'trận đấu', '/mætʃ/', 'The match starts soon.']]),
    Question.choice('What does "Practise" mean?', ['Luyện tập', 'Thi đấu', 'Cổ vũ'], 'Luyện tập',
        save: [['Practise', 'luyện tập', '/ˈpræktɪs/', 'We practise every day.']]),
    Question.match('Match the words', [['win', 'thắng'], ['lose', 'thua'], ['team', 'đội'], ['score', 'tỉ số']]),
    Question.listenType('Type what you hear', 'Our team won the game'),
    Question.listenType('Type what you hear', 'He runs faster than me'),
    Question.order('Put the words in order', 'Tôi đi bơi hai lần một tuần.', ['I', 'swim', 'twice', 'a', 'week']),
    Question.order('Put the words in order', 'Bạn thích môn thể thao nào?', ['Which', 'sport', 'do', 'you', 'like']),
    Question.fill('Complete the sentence', 'She is good ___ badminton.', ['at', 'in', 'on'], 'at'),
  ]),
  Lesson('Comparisons', [
    Question.choice('What does "Cheaper" mean?', ['Rẻ hơn', 'Đắt hơn', 'Nặng hơn'], 'Rẻ hơn',
        save: [['Cheaper', 'rẻ hơn', '/ˈtʃiːpə/', 'This one is cheaper.']]),
    Question.choice('What does "Taller" mean?', ['Cao hơn', 'Ngắn hơn', 'Già hơn'], 'Cao hơn',
        save: [['Taller', 'cao hơn', '/ˈtɔːlə/', 'Nam is taller than me.']]),
    Question.match('Match the words', [['big', 'small'], ['hot', 'cold'], ['fast', 'slow'], ['old', 'new']]),
    Question.listenType('Type what you hear', 'This bag is heavier than that'),
    Question.listenType('Type what you hear', 'It is the best day'),
    Question.order('Put the words in order', 'Anh tôi lớn tuổi hơn tôi.', ['My', 'brother', 'is', 'older', 'than', 'me']),
    Question.order('Put the words in order', 'Đây là phòng nhỏ nhất.', ['This', 'is', 'the', 'smallest', 'room']),
    Question.fill('Complete the sentence', 'English is ___ interesting than I thought.', ['more', 'most', 'much'], 'more'),
  ]),
  Lesson('Rules and Advice', [
    Question.choice('What does "Should" mean?', ['Nên', 'Phải', 'Có thể'], 'Nên',
        save: [['Should', 'nên', '/ʃʊd/', 'You should rest.']]),
    Question.choice('What does "Forbidden" mean?', ['Bị cấm', 'Được phép', 'Bắt buộc'], 'Bị cấm',
        save: [['Forbidden', 'bị cấm', '/fəˈbɪdn/', 'Smoking is forbidden.']]),
    Question.match('Match the words', [['quiet', 'yên lặng'], ['careful', 'cẩn thận'], ['polite', 'lịch sự'], ['late', 'trễ']]),
    Question.listenType('Type what you hear', 'You must stop at red lights'),
    Question.listenType('Type what you hear', 'Do not park here'),
    Question.order('Put the words in order', 'Bạn nên đi ngủ sớm.', ['You', 'should', 'go', 'to', 'bed', 'early']),
    Question.order('Put the words in order', 'Chúng ta phải mặc đồng phục.', ['We', 'have', 'to', 'wear', 'uniforms']),
    Question.fill('Complete the sentence', 'You ___ not use your phone during the exam.', ['must', 'are', 'do'], 'must'),
  ]),
  Lesson('Phone Calls', [
    Question.choice('What does "Message" mean?', ['Tin nhắn', 'Cuộc gọi', 'Số máy'], 'Tin nhắn',
        save: [['Message', 'tin nhắn', '/ˈmesɪdʒ/', 'Can I leave a message?']]),
    Question.choice('What does "Busy" mean?', ['Bận', 'Rảnh', 'Vắng'], 'Bận',
        save: [['Busy', 'bận', '/ˈbɪzi/', 'The line is busy.']]),
    Question.match('Match the words', [['call', 'gọi'], ['answer', 'trả lời'], ['ring', 'đổ chuông'], ['text', 'nhắn tin']]),
    Question.listenType('Type what you hear', 'May I speak to Lan'),
    Question.listenType('Type what you hear', 'I will call you back'),
    Question.order('Put the words in order', 'Xin chờ một chút.', ['Please', 'hold', 'on', 'a', 'moment']),
    Question.order('Put the words in order', 'Tôi không nghe rõ bạn.', ['I', 'cannot', 'hear', 'you', 'clearly']),
    Question.fill('Complete the sentence', 'Sorry, you have the ___ number.', ['wrong', 'bad', 'false'], 'wrong'),
  ]),
  Lesson('Nature', [
    Question.choice('What does "Forest" mean?', ['Khu rừng', 'Sa mạc', 'Cánh đồng'], 'Khu rừng',
        save: [['Forest', 'khu rừng', '/ˈfɒrɪst/', 'The forest is green.']]),
    Question.choice('What does "Recycle" mean?', ['Tái chế', 'Vứt bỏ', 'Đốt cháy'], 'Tái chế',
        save: [['Recycle', 'tái chế', '/ˌriːˈsaɪkl/', 'We recycle paper.']]),
    Question.match('Match the words', [['river', 'con sông'], ['lake', 'hồ nước'], ['tree', 'cái cây'], ['flower', 'bông hoa']]),
    Question.listenType('Type what you hear', 'We should save water'),
    Question.listenType('Type what you hear', 'The air is very clean'),
    Question.order('Put the words in order', 'Đừng xả rác ở đây.', ['Do', 'not', 'litter', 'here']),
    Question.order('Put the words in order', 'Tôi trồng cây vào mùa xuân.', ['I', 'plant', 'trees', 'in', 'spring']),
    Question.fill('Complete the sentence', 'Plastic bags are bad ___ the environment.', ['for', 'at', 'with'], 'for'),
  ]),
  Lesson('Experiences', [
    Question.choice('What does "Ever" mean?', ['Đã từng', 'Chưa bao giờ', 'Thường xuyên'], 'Đã từng',
        save: [['Ever', 'đã từng', '/ˈevə/', 'Have you ever flown?']]),
    Question.choice('What does "Abroad" mean?', ['Ở nước ngoài', 'Ở nhà', 'Trong thành phố'], 'Ở nước ngoài',
        save: [['Abroad', 'ở nước ngoài', '/əˈbrɔːd/', 'She works abroad.']]),
    Question.match('Match the words', [['been', 'đã đến'], ['done', 'đã làm'], ['seen', 'đã thấy'], ['eaten', 'đã ăn']]),
    Question.listenType('Type what you hear', 'I have never seen snow'),
    Question.listenType('Type what you hear', 'He has just arrived'),
    Question.order('Put the words in order', 'Tôi đã đến Huế hai lần.', ['I', 'have', 'been', 'to', 'Hue', 'twice']),
    Question.order('Put the words in order', 'Cô ấy vẫn chưa ăn xong.', ['She', 'has', 'not', 'finished', 'eating', 'yet']),
    Question.fill('Complete the sentence', 'I have lived here ___ 2020.', ['since', 'for', 'from'], 'since'),
  ]),
];
