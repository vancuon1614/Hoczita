import 'dart:math';
import '../models/game_question.dart';
import '../widgets/floating_shapes_counting_board.dart';
import '../../../core/services/vocab_sync_service.dart';

class VocabItem {
  final String en;
  final String vi;
  final String category;

  final String? transcription;
  final String? example;
  final String? customImageUrl;

  const VocabItem(
    this.en,
    this.vi,
    this.category, {
    this.transcription,
    this.example,
    this.customImageUrl,
  });
}

class GameContent {
  static final Random _random = Random();
  static final _scrambleBag = _VocabShuffleBag();
  static final _flashcardBag = _VocabShuffleBag();
  static final _pictureBag = _VocabShuffleBag();
  static final _memoryBag = _VocabShuffleBag();
  static final _scramblePattern = RegExp(r'^[A-Z]{3,10}$');

  // The 120 vocabulary items divided into 12 topics (10 items each)
  /// Danh sách từ vựng đồng bộ động từ Cloud (VocabSyncService).
  /// Tự động fallback về defaultVocab khi offline hoặc chưa đồng bộ.
  static List<VocabItem> get allVocab {
    try {
      final list = VocabSyncService.instance.vocabList;
      if (list.isNotEmpty) return list;
    } catch (_) {}
    return defaultVocab;
  }

  static List<VocabItem> getWordScrambleWords() {
    const roundSize = 10;
    bool isPlayable(VocabItem item) {
      final word = _wordKey(item);
      return _scramblePattern.hasMatch(word) && word.split('').toSet().length > 1;
    }

    final pool = allVocab.where(isPlayable).toList();
    if (pool.map(_wordKey).toSet().length < roundSize) {
      pool.addAll(defaultVocab.where(isPlayable));
    }
    return _scrambleBag.draw(pool, roundSize);
  }

  static List<VocabItem> getMemoryMatchPairs() {
    const pairCount = 8;
    final pool = allVocab;
    return _memoryBag.draw(
      pool.map(_wordKey).toSet().length < pairCount ? [...pool, ...defaultVocab] : pool,
      pairCount,
    );
  }

  // The 120 vocabulary items divided into 12 topics (10 items each) as fallback
  static const List<VocabItem> defaultVocab = [
    // 1. animals
    VocabItem('Dog', 'Con chó', 'animal'),
    VocabItem('Cat', 'Con mèo', 'animal'),
    VocabItem('Lion', 'Sư tử', 'animal'),
    VocabItem('Elephant', 'Con voi', 'animal'),
    VocabItem('Monkey', 'Con khỉ', 'animal'),
    VocabItem('Rabbit', 'Con thỏ', 'animal'),
    VocabItem('Bear', 'Con gấu', 'animal'),
    VocabItem('Tiger', 'Con hổ', 'animal'),
    VocabItem('Sheep', 'Con cừu', 'animal'),
    VocabItem('Pig', 'Con lợn', 'animal'),

    // 2. fruits
    VocabItem('Apple', 'Quả táo', 'fruits'),
    VocabItem('Banana', 'Quả chuối', 'fruits'),
    VocabItem('Orange', 'Quả cam', 'fruits'),
    VocabItem('Watermelon', 'Dưa hấu', 'fruits'),
    VocabItem('Strawberry', 'Dâu tây', 'fruits'),
    VocabItem('Grape', 'Quả nho', 'fruits'),
    VocabItem('Mango', 'Quả xoài', 'fruits'),
    VocabItem('Pineapple', 'Quả dứa', 'fruits'),
    VocabItem('Peach', 'Quả đào', 'fruits'),
    VocabItem('Cherry', 'Quả anh đào', 'fruits'),

    // 3. vegatable
    VocabItem('Carrot', 'Củ cà rốt', 'vegatable'),
    VocabItem('Tomato', 'Quả cà chua', 'vegatable'),
    VocabItem('Potato', 'Củ khoai tây', 'vegatable'),
    VocabItem('Corn', 'Bắp ngô', 'vegatable'),
    VocabItem('Broccoli', 'Súp lơ xanh', 'vegatable'),
    VocabItem('Pumpkin', 'Quả bí ngô', 'vegatable'),
    VocabItem('Onion', 'Củ hành tây', 'vegatable'),
    VocabItem('Cucumber', 'Quả dưa chuột', 'vegatable'),
    VocabItem('Mushroom', 'Cây nấm', 'vegatable'),
    VocabItem('Pea', 'Hạt đậu Hà Lan', 'vegatable'),

    // 4. Transportation
    VocabItem('Car', 'Ô tô', 'Transportation'),
    VocabItem('Airplane', 'Máy bay', 'Transportation'),
    VocabItem('Train', 'Tàu hỏa', 'Transportation'),
    VocabItem('Bicycle', 'Xe đạp', 'Transportation'),
    VocabItem('Ship', 'Tàu thủy', 'Transportation'),
    VocabItem('Helicopter', 'Trực thăng', 'Transportation'),
    VocabItem('Bus', 'Xe buýt', 'Transportation'),
    VocabItem('Truck', 'Xe tải', 'Transportation'),
    VocabItem('Rocket', 'Tên lửa', 'Transportation'),
    VocabItem('Motorbike', 'Xe máy', 'Transportation'),

    // 5. school
    VocabItem('Book', 'Quyển sách', 'school'),
    VocabItem('Pen', 'Bút mực', 'school'),
    VocabItem('Pencil', 'Bút chì', 'school'),
    VocabItem('Backpack', 'Balo', 'school'),
    VocabItem('Eraser', 'Cục tẩy', 'school'),
    VocabItem('Ruler', 'Thước kẻ', 'school'),
    VocabItem('Scissors', 'Kéo thủ công', 'school'),
    VocabItem('Globe', 'Quả địa cầu', 'school'),
    VocabItem('Desk', 'Bàn học', 'school'),
    VocabItem('Chair', 'Ghế ngồi', 'school'),

    // 6. home
    VocabItem('Sofa', 'Ghế sofa', 'home'),
    VocabItem('Bed', 'Giường ngủ', 'home'),
    VocabItem('Table', 'Bàn tròn', 'home'),
    VocabItem('Lamp', 'Đèn ngủ', 'home'),
    VocabItem('Clock', 'Đồng hồ', 'home'),
    VocabItem('Key', 'Chìa khóa', 'home'),
    VocabItem('Cup', 'Cốc nước', 'home'),
    VocabItem('Door', 'Cửa ra vào', 'home'),
    VocabItem('Window', 'Cửa sổ', 'home'),
    VocabItem('Mirror', 'Cái gương', 'home'),

    // 7. nature
    VocabItem('Sun', 'Mặt trời', 'nature'),
    VocabItem('Moon', 'Mặt trăng', 'nature'),
    VocabItem('Star', 'Ngôi sao', 'nature'),
    VocabItem('Cloud', 'Đám mây', 'nature'),
    VocabItem('Rainbow', 'Cầu vồng', 'nature'),
    VocabItem('Tree', 'Cây xanh', 'nature'),
    VocabItem('Flower', 'Bông hoa', 'nature'),
    VocabItem('Rain', 'Mưa', 'nature'),
    VocabItem('Snow', 'Tuyết', 'nature'),
    VocabItem('Wind', 'Gió', 'nature'),

    // 8. space
    VocabItem('Astronaut', 'Phi hành gia', 'space'),
    VocabItem('Spaceship', 'Tàu vũ trụ', 'space'),
    VocabItem('Earth', 'Trái Đất', 'space'),
    VocabItem('Mars', 'Sao Hỏa', 'space'),
    VocabItem('Rover', 'Xe tự hành vũ trụ', 'space'),
    VocabItem('UFO', 'Đĩa bay', 'space'),
    VocabItem('Telescope', 'Kính thiên văn', 'space'),
    VocabItem('Satellite', 'Vệ tinh', 'space'),
    VocabItem('Meteor', 'Sao băng', 'space'),
    VocabItem('Spacesuit', 'Bộ đồ phi hành', 'space'),

    // 9. sea
    VocabItem('Fish', 'Con cá', 'sea'),
    VocabItem('Shark', 'Cá mập', 'sea'),
    VocabItem('Whale', 'Cá voi', 'sea'),
    VocabItem('Dolphin', 'Cá heo', 'sea'),
    VocabItem('Octopus', 'Bạch tuộc', 'sea'),
    VocabItem('Crab', 'Con cua', 'sea'),
    VocabItem('Starfish', 'Sao biển', 'sea'),
    VocabItem('Turtle', 'Rùa biển', 'sea'),
    VocabItem('Seahorse', 'Cá ngựa', 'sea'),
    VocabItem('Jellyfish', 'Con sứa', 'sea'),

    // 10. toy
    VocabItem('Soccer', 'Bóng đá', 'toy'),
    VocabItem('Basketball', 'Bóng rổ', 'toy'),
    VocabItem('Kite', 'Cánh diều', 'toy'),
    VocabItem('Slide', 'Cầu trượt', 'toy'),
    VocabItem('Balloon', 'Bóng bay', 'toy'),
    VocabItem('Doll', 'Búp bê', 'toy'),
    VocabItem('Teddy', 'Gấu bông', 'toy'),
    VocabItem('Robot', 'Rô bốt đồ chơi', 'toy'),
    VocabItem('Yo-yo', 'Đồ chơi yo-yo', 'toy'),
    VocabItem('Swing', 'Xích đu', 'toy'),

    // 11. clothing
    VocabItem('Shirt', 'Áo thun', 'clothing'),
    VocabItem('Pants', 'Quần dài', 'clothing'),
    VocabItem('Dress', 'Váy liền', 'clothing'),
    VocabItem('Hat', 'Mũ', 'clothing'),
    VocabItem('Shoes', 'Giày', 'clothing'),
    VocabItem('Socks', 'Tất/Vớ', 'clothing'),
    VocabItem('Jacket', 'Áo khoác', 'clothing'),
    VocabItem('Glasses', 'Kính mắt', 'clothing'),
    VocabItem('Scarf', 'Khăn quàng', 'clothing'),
    VocabItem('Boots', 'Ủng', 'clothing'),

    // 12. food
    VocabItem('Bread', 'Bánh mì', 'food'),
    VocabItem('Milk', 'Sữa', 'food'),
    VocabItem('Ice cream', 'Kem', 'food'),
    VocabItem('Lollipop', 'Kẹo mút', 'food'),
    VocabItem('Cake', 'Bánh ngọt', 'food'),
    VocabItem('Pizza', 'Bánh pizza', 'food'),
    VocabItem('Egg', 'Quả trứng', 'food'),
    VocabItem('Cheese', 'Phô mai', 'food'),
    VocabItem('Burger', 'Hamburger', 'food'),
    VocabItem('Juice', 'Nước ép', 'food'),
  ];

  static String getVocabEmoji(String en) {
    switch (en.toLowerCase().trim()) {
      case 'dog': return '🐶';
      case 'cat': return '🐱';
      case 'lion': return '🦁';
      case 'elephant': return '🐘';
      case 'monkey': return '🐵';
      case 'rabbit': return '🐰';
      case 'bear': return '🐻';
      case 'tiger': return '🐯';
      case 'sheep': return '🐑';
      case 'pig': return '🐷';
      case 'apple': return '🍎';
      case 'banana': return '🍌';
      case 'orange': return '🍊';
      case 'watermelon': return '🍉';
      case 'strawberry': return '🍓';
      case 'grape': return '🍇';
      case 'mango': return '🥭';
      case 'pineapple': return '🍍';
      case 'peach': return '🍑';
      case 'cherry': return '🍒';
      case 'carrot': return '🥕';
      case 'tomato': return '🍅';
      case 'potato': return '🥔';
      case 'corn': return '🌽';
      case 'broccoli': return '🥦';
      case 'pumpkin': return '🎃';
      case 'onion': return '🧅';
      case 'cucumber': return '🥒';
      case 'mushroom': return '🍄';
      case 'pea': return '🫛';
      case 'car': return '🚗';
      case 'airplane': return '✈️';
      case 'train': return '🚆';
      case 'bicycle': return '🚲';
      case 'ship': return '🚢';
      case 'helicopter': return '🚁';
      case 'bus': return '🚌';
      case 'motorcycle': return '🏍️';
      case 'boat': return '🚤';
      case 'truck': return '🚚';
      case 'book': return '📖';
      case 'pen': return '🖊️';
      case 'pencil': return '✏️';
      case 'ruler': return '📏';
      case 'eraser': return '🧼';
      case 'backpack': return '🎒';
      case 'desk': return '🪑';
      case 'chair': return '🪑';
      case 'computer': return '💻';
      case 'clock': return '⏰';
      case 'bed': return '🛏️';
      case 'table': return '🪵';
      case 'sofa': return '🛋️';
      case 'lamp': return '💡';
      case 'door': return '🚪';
      case 'window': return '🪟';
      case 'cup': return '🥤';
      case 'spoon': return '🥄';
      case 'fork': return '🍴';
      case 'plate': return '🍽️';
      case 'tree': return '🌳';
      case 'flower': return '🌸';
      case 'sun': return '☀️';
      case 'moon': return '🌙';
      case 'star': return '⭐';
      case 'cloud': return '☁️';
      case 'rain': return '🌧️';
      case 'mountain': return '⛰️';
      case 'river': return '🌊';
      case 'rainbow': return '🌈';
      case 'rocket': return '🚀';
      case 'planet': return '🪐';
      case 'astronaut': return '👨‍🚀';
      case 'comet': return '☄️';
      case 'telescope': return '🔭';
      case 'satellite': return '🛰️';
      case 'fish': return '🐟';
      case 'shark': return '🦈';
      case 'whale': return '🐋';
      case 'dolphin': return '🐬';
      case 'octopus': return '🐙';
      case 'crab': return '🦀';
      case 'turtle': return '🐢';
      case 'jellyfish': return '🪼';
      case 'shell': return '🐚';
      case 'starfish': return '⭐';
      case 'ball': return '⚽';
      case 'doll': return '🪆';
      case 'robot': return '🤖';
      case 'kite': return '🪁';
      case 'balloon': return '🎈';
      case 'puzzle': return '🧩';
      case 'drum': return '🥁';
      case 'shirt': return '👕';
      case 'pants': return '👖';
      case 'dress': return '👗';
      case 'hat': return '🧢';
      case 'shoes': return '👟';
      case 'socks': return '🧦';
      case 'jacket': return '🧥';
      case 'glasses': return '👓';
      case 'scarf': return '🧣';
      case 'boots': return '👢';
      case 'bread': return '🍞';
      case 'milk': return '🥛';
      case 'ice cream': return '🍦';
      case 'lollipop': return '🍭';
      case 'cake': return '🎂';
      case 'pizza': return '🍕';
      case 'egg': return '🥚';
      case 'cheese': return '🧀';
      case 'burger': return '🍔';
      case 'juice': return '🧃';
      default: return '✨';
    }
  }

  // Helper function to build Supabase URL mapping based on user's exact folder and filename casing
  static String getSupabaseImageUrl(VocabItem item) {
    if (item.customImageUrl != null && item.customImageUrl!.isNotEmpty) {
      return item.customImageUrl!;
    }
    // Encodes characters like space to %20, and appends .jpg extension
    final encodedFilename = Uri.encodeComponent('${item.en}.jpg');
    return 'https://sinqzsswmecneliyjfrg.supabase.co/storage/v1/object/public/game-assets/${item.category}/$encodedFilename';
  }

  // Helper to generate 3 wrong choices from the same category to make it educational
  static List<String> getWrongChoices(VocabItem correctItem, {required bool isEnglish}) {
    final sameCategoryItems = allVocab
        .where((item) => item.category == correctItem.category && item.en != correctItem.en)
        .toList();
    sameCategoryItems.shuffle();
    final selectedItems = sameCategoryItems.take(3).toList();
    return selectedItems.map((item) => isEnglish ? item.en : item.vi).toList();
  }

  // 1. Flashcard Speed Run Data Generator (using the new 120 vocabulary pool)
  static List<GameQuestion> getFlashcardQuestions() {
    final selected = _flashcardBag.draw(allVocab, 10);

    return selected.map((item) {
      final String correct = item.vi;
      final List<String> wrongs = getWrongChoices(item, isEnglish: false);
      final List<String> choices = [correct, ...wrongs]..shuffle();
      
      final String imageUrl = getSupabaseImageUrl(item);

      return GameQuestion(
        prompt: 'What does "${item.en}" mean?',
        visualAsset: imageUrl,
        choices: choices,
        correctAnswer: correct,
      );
    }).toList();
  }

  // 2. Picture Guess Data Generator (using the new 120 vocabulary pool + Supabase URLs)
  static List<GameQuestion> getPictureGuessQuestions() {
    final selected = _pictureBag.draw(allVocab, 10);

    return selected.map((item) {
      final String correct = item.en;
      final List<String> wrongs = getWrongChoices(item, isEnglish: true);
      final List<String> choices = [correct, ...wrongs]..shuffle();
      final String imageUrl = getSupabaseImageUrl(item);
      
      return GameQuestion(
        prompt: 'Which English word matches this picture?',
        visualAsset: imageUrl,
        choices: choices,
        correctAnswer: correct,
      );
    }).toList();
  }

  // 3. Fast Counting Data Generator (Xen kẽ Mẫu 1: Đếm chọn lọc & Mẫu 2: Đếm chồng lớp)
  static List<GameQuestion> getCountingQuestions() {
    final List<GameQuestion> questions = [];

    for (int i = 0; i < 10; i++) {
      final scene = CountingSceneData.generate(
        isOverlap: i.isOdd,
        random: _random,
      );
      final int count = scene.targetCount;
      final String correct = count.toString();

      final Set<int> wrongs = {count};
      while (wrongs.length < 4) {
        int wrong = count + _random.nextInt(5) - 2;
        if (wrong > 0) wrongs.add(wrong);
      }

      final List<String> choices = wrongs.map((e) => e.toString()).toList()..shuffle(_random);

      questions.add(
        GameQuestion(
          prompt: scene.prompt,
          visualAsset: scene.encode(),
          choices: choices,
          correctAnswer: correct,
        ),
      );
    }

    return questions;
  }

  // 4. Math Ops (Tàu Hỏa Thêm Bớt) Data Generator
  static List<GameQuestion> getMathOpsQuestions() {
    final List<GameQuestion> questions = [];

    for (int i = 0; i < 10; i++) {
      final bool isAddition = _random.nextBool();
      late int num1;
      late int num2;
      late String op;
      late int result;

      if (isAddition) {
        op = '+';
        num1 = _random.nextInt(71) + 10; // 10 to 80
        num2 = _random.nextInt(100 - num1) + 1; // 1 to 100-num1
        result = num1 + num2;
      } else {
        op = '-';
        num1 = _random.nextInt(81) + 20; // 20 to 100
        num2 = _random.nextInt(num1 - 1) + 1; // 1 to num1-1
        result = num1 - num2;
      }

      final String correct = result.toString();
      
      final Set<int> wrongs = {result};
      while (wrongs.length < 4) {
        int wrong = result + _random.nextInt(9) - 4; // -4 to +4
        if (wrong >= 1 && wrong <= 100) {
          wrongs.add(wrong);
        } else {
          wrongs.add(_random.nextInt(100) + 1);
        }
      }

      final List<String> choices = wrongs.map((e) => e.toString()).toList()..shuffle();

      questions.add(
        GameQuestion(
          prompt: 'Hãy tính nhanh kết quả của phép tính:',
          visualAsset: '$num1 $op $num2 = ?',
          choices: choices,
          correctAnswer: correct,
        ),
      );
    }

    return questions;
  }

  // 5. Left-Right Comparison Data Generator (Chiếc Cân Toán Học)
  static List<GameQuestion> getComparisonQuestions() {
    const emojis = ['🍎', '📚', '⭐'];
    const totalQuestions = 10;
    const maxDiff = 100;
    const maxConsecutive = 3;

    int sumOf(List<int> cards) => cards.fold(0, (a, b) => a + b);

    List<int> finalizeOrder(List<int> values) {
      values.sort();
      return _random.nextBool() ? values : values.reversed.toList();
    }

    List<int> makeCards() {
      final count = 1 + _random.nextInt(4);
      final values = List.generate(count, (_) => 1 + _random.nextInt(299));
      if (count >= 3) {
        for (var i = 0; i < count; i++) {
          values[i] = i < (count == 4 ? 2 : 1)
              ? 101 + _random.nextInt(99)
              : 1 + _random.nextInt(99);
        }
      }
      if (count == 4) {
        // Hai thẻ nhỏ có tổng là bội số của 10.
        final first = values[2];
        final candidates = List.generate(99, (i) => i + 1)
            .where((v) => (v + first) % 10 == 0)
            .toList();
        values[3] = candidates[_random.nextInt(candidates.length)];
      }
      return finalizeOrder(values);
    }

    List<int>? makeCardsForSumWithCount(int targetSum, int count) {
      if (count == 1) {
        return (targetSum >= 1 && targetSum <= 299) ? [targetSum] : null;
      }
      if (count == 2) {
        final minA = (targetSum - 299).clamp(1, 299);
        final maxA = (targetSum - 1).clamp(1, 299);
        if (targetSum < 2 || targetSum > 598 || minA > maxA) return null;
        final a = minA + _random.nextInt(maxA - minA + 1);
        return finalizeOrder([a, targetSum - a]);
      }
      if (count == 3) {
        if (targetSum < 103 || targetSum > 397) return null;
        final minBig = (targetSum - 198).clamp(101, 199);
        final maxBig = (targetSum - 2).clamp(101, 199);
        if (minBig > maxBig) return null;
        final big = minBig + _random.nextInt(maxBig - minBig + 1);
        final rem = targetSum - big;
        if (rem < 2 || rem > 198) return null;
        final minS = (rem - 99).clamp(1, 99);
        final maxS = (rem - 1).clamp(1, 99);
        if (minS > maxS) return null;
        final s1 = minS + _random.nextInt(maxS - minS + 1);
        return finalizeOrder([big, s1, rem - s1]);
      }
      if (count == 4) {
        if (targetSum < 212 || targetSum > 588) return null;
        final minSmallSum = (targetSum - 398).clamp(10, 190);
        final maxSmallSum = (targetSum - 202).clamp(10, 190);
        final smallSums = <int>[];
        for (var s = ((minSmallSum + 9) ~/ 10) * 10; s <= maxSmallSum; s += 10) {
          if (s >= 10 && s <= 190) {
            final bigCheck = targetSum - s;
            if (bigCheck >= 202 && bigCheck <= 398) smallSums.add(s);
          }
        }
        if (smallSums.isEmpty) return null;
        final smallSum = smallSums[_random.nextInt(smallSums.length)];
        final bigSum = targetSum - smallSum;
        final minBig = (bigSum - 199).clamp(101, 199);
        final maxBig = (bigSum - 101).clamp(101, 199);
        final minS = (smallSum - 99).clamp(1, 99);
        final maxS = (smallSum - 1).clamp(1, 99);
        if (minBig > maxBig || minS > maxS) return null;
        final b1 = minBig + _random.nextInt(maxBig - minBig + 1);
        final s1 = minS + _random.nextInt(maxS - minS + 1);
        return finalizeOrder([b1, bigSum - b1, s1, smallSum - s1]);
      }
      return null;
    }

    List<int>? makeCardsForSum(int targetSum, {int? avoidCount}) {
      final counts = [1, 2, 3, 4]..shuffle(_random);
      if (avoidCount != null) {
        counts.remove(avoidCount);
        counts.add(avoidCount);
      }
      for (final count in counts) {
        final cards = makeCardsForSumWithCount(targetSum, count);
        if (cards != null) return cards;
      }
      return null;
    }

    List<String> buildRelationSequence() {
      final eqCount = 1 + _random.nextInt(2); // 1 hoặc 2 câu '='
      final rem = totalQuestions - eqCount;
      final gtCount = rem.isEven ? rem ~/ 2 : (rem ~/ 2) + _random.nextInt(2);
      final ltCount = rem - gtCount;

      for (var attempt = 0; attempt < 200; attempt++) {
        final remaining = {'=': eqCount, '>': gtCount, '<': ltCount};
        final seq = <String>[];
        var lastDir = '';
        var run = 0;
        var ok = true;

        for (var i = 0; i < totalQuestions; i++) {
          final candidates = remaining.entries
              .where((e) => e.value > 0)
              .map((e) => e.key)
              .where((rel) => rel == '=' || rel != lastDir || run < maxConsecutive)
              .toList();
          if (candidates.isEmpty) {
            ok = false;
            break;
          }
          // Ưu tiên loại còn lại nhiều hơn để '<' và '>' xen kẽ đều.
          candidates.sort((a, b) => remaining[b]!.compareTo(remaining[a]!));
          final pick = (candidates.length > 1 && _random.nextBool())
              ? candidates[_random.nextInt(candidates.length)]
              : candidates.first;
          seq.add(pick);
          remaining[pick] = remaining[pick]! - 1;
          if (pick == '=') {
            lastDir = '';
            run = 0;
          } else if (pick == lastDir) {
            run++;
          } else {
            lastDir = pick;
            run = 1;
          }
        }
        if (ok) return seq;
      }

      // Phương án dự phòng tất định: xen kẽ '>' / '<' và chèn '='.
      final seq = <String>[];
      var g = gtCount;
      var l = ltCount;
      var e = eqCount;
      var preferGt = true;
      while (seq.length < totalQuestions) {
        if (preferGt && g > 0) {
          seq.add('>');
          g--;
        } else if (!preferGt && l > 0) {
          seq.add('<');
          l--;
        } else if (e > 0) {
          seq.add('=');
          e--;
        } else if (g > 0) {
          seq.add('>');
          g--;
        } else if (l > 0) {
          seq.add('<');
          l--;
        }
        preferGt = !preferGt;
      }
      return seq;
    }

    final relations = buildRelationSequence();
    final questions = <GameQuestion>[];
    for (final rel in relations) {
      List<int> left;
      List<int> right;
      if (rel == '=') {
        left = makeCards();
        final targetSum = sumOf(left);
        right = makeCardsForSum(targetSum, avoidCount: left.length) ??
            List<int>.from(left.reversed);
      } else {
        left = makeCards();
        final leftTotal = sumOf(left);
        List<int>? candidateRight;
        for (var attempt = 0; attempt < 200; attempt++) {
          final trial = makeCards();
          final diff = (leftTotal - sumOf(trial)).abs();
          if (diff >= 1 && diff <= maxDiff) {
            candidateRight = trial;
            break;
          }
        }
        if (candidateRight == null) {
          final goLower = leftTotal > 1 && (_random.nextBool() || leftTotal >= 598);
          final delta = 1 + _random.nextInt(maxDiff);
          final targetSum = goLower
              ? (leftTotal - delta).clamp(1, leftTotal - 1)
              : (leftTotal + delta).clamp(leftTotal + 1, 598);
          candidateRight = makeCardsForSum(targetSum) ??
              makeCardsForSum(leftTotal > 1 ? leftTotal - 1 : leftTotal + 1)!;
        }
        right = candidateRight;
        final leftSum = sumOf(left);
        final rightSum = sumOf(right);
        if ((rel == '>' && leftSum < rightSum) ||
            (rel == '<' && leftSum > rightSum)) {
          final temp = left;
          left = right;
          right = temp;
        }
      }

      final leftTotal = sumOf(left);
      final rightTotal = sumOf(right);
      final greater = _random.nextBool();
      final icon = emojis[_random.nextInt(emojis.length)];
      questions.add(GameQuestion(
        prompt: greater ? 'Bên nào có tổng lớn hơn?' : 'Bên nào có tổng bé hơn?',
        visualAsset: icon,
        leftValues: left,
        rightValues: right,
        comparisonLeft: left.map((v) => '$icon $v').join(' + '),
        comparisonRight: right.map((v) => '$icon $v').join(' + '),
        choices: const ['Bên trái', 'Bên phải', 'Bằng nhau'],
        correctAnswer: leftTotal == rightTotal
            ? 'Bằng nhau'
            : ((leftTotal > rightTotal) == greater ? 'Bên trái' : 'Bên phải'),
      ));
    }

    return questions;
  }
}

String _wordKey(VocabItem item) => item.en.trim().toUpperCase();

class _VocabShuffleBag {
  final Set<String> _used = {};
  Set<String> _previousDraw = {};

  List<VocabItem> draw(Iterable<VocabItem> pool, int count) {
    final words = <String, VocabItem>{};
    for (final item in pool) {
      words.putIfAbsent(_wordKey(item), () => item);
    }
    _used.removeWhere((word) => !words.containsKey(word));

    final shuffled = words.keys.toList()..shuffle();
    final drawn = shuffled.where((word) => !_used.contains(word)).take(count).toSet();
    _used.addAll(drawn);

    if (drawn.length < count && shuffled.length > drawn.length) {
      final refill = shuffled.where((word) => !drawn.contains(word)).toList();
      final extra = [
        ...refill.where((word) => !_previousDraw.contains(word)),
        ...refill.where(_previousDraw.contains),
      ].take(count - drawn.length);
      _used
        ..clear()
        ..addAll(extra);
      drawn.addAll(extra);
    }

    if (drawn.isNotEmpty) _previousDraw = drawn;
    return drawn.map((word) => words[word]!).toList();
  }
}
