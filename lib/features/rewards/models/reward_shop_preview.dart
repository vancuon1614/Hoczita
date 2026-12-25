import 'package:flutter/foundation.dart';

enum RewardKind { hint, title }

enum RewardSymbol {
  math,
  vocabulary,
  skip,
  trophy,
  collection,
  streak,
  alphabet,
  star,
}

enum RedemptionResult { success, insufficientPoints, alreadyOwned }

@immutable
class RewardOffer {
  const RewardOffer({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.kind,
    required this.symbol,
    this.quantity = 1,
    this.minimumStreak = 0,
  });
  final String id;
  final String name;
  final String description;
  final int price;
  final int quantity;
  final RewardKind kind;
  final RewardSymbol symbol;
  final int minimumStreak;

  factory RewardOffer.fromJson(Map<String, dynamic> json) => RewardOffer(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    price: (json['price'] as num).toInt(),
    quantity: (json['quantity'] as num).toInt(),
    kind: RewardKind.values.byName(json['kind'] as String),
    symbol: RewardSymbol.values.byName(json['symbol'] as String),
    minimumStreak: (json['minimum_streak'] as num?)?.toInt() ?? 0,
  );
}

const rewardOffers = <RewardOffer>[
  RewardOffer(
    id: 'math_hint',
    name: 'Gợi ý giải Toán (x3)',
    description: 'Gợi mở từng bước để bạn tự tìm ra lời giải.',
    price: 30,
    quantity: 3,
    kind: RewardKind.hint,
    symbol: RewardSymbol.math,
  ),
  RewardOffer(
    id: 'vocabulary_hint',
    name: 'Gợi ý từ vựng (x5)',
    description: 'Khám phá chữ cái đầu và gợi ý nghĩa của từ.',
    price: 45,
    quantity: 5,
    kind: RewardKind.hint,
    symbol: RewardSymbol.vocabulary,
  ),
  RewardOffer(
    id: 'skip_question',
    name: 'Lượt bỏ qua câu hỏi (x2)',
    description: 'Tiếp tục lượt học khi gặp một câu cần ôn thêm.',
    price: 60,
    quantity: 2,
    kind: RewardKind.hint,
    symbol: RewardSymbol.skip,
  ),
  RewardOffer(
    id: 'little_mathematician',
    name: 'Nhà Toán Học Nhí',
    description: 'Một huy hiệu dành cho niềm yêu thích những con số.',
    price: 120,
    kind: RewardKind.title,
    symbol: RewardSymbol.trophy,
  ),
  RewardOffer(
    id: 'word_collector',
    name: 'Nhà Sưu Tập Từ Vựng',
    description: 'Thêm sắc màu ngôn ngữ bên cạnh tên của bạn.',
    price: 150,
    kind: RewardKind.title,
    symbol: RewardSymbol.collection,
  ),
  RewardOffer(
    id: 'streak_warrior',
    name: 'Chiến Binh Chuỗi Ngày',
    description: 'Mang tinh thần học tập bền bỉ vào hồ sơ của bạn.',
    price: 200,
    kind: RewardKind.title,
    symbol: RewardSymbol.streak,
    minimumStreak: 7,
  ),
  RewardOffer(
    id: 'number_wizard',
    name: 'Phù Thủy Con Số',
    description: 'Một chút phép màu cho hành trình khám phá Toán học.',
    price: 180,
    kind: RewardKind.title,
    symbol: RewardSymbol.math,
  ),
  RewardOffer(
    id: 'alphabet_friend',
    name: 'Người Bạn Chữ Cái',
    description: 'Người bạn nhỏ trên hành trình làm quen Tiếng Anh.',
    price: 100,
    kind: RewardKind.title,
    symbol: RewardSymbol.alphabet,
  ),
  RewardOffer(
    id: 'diligent_star',
    name: 'Ngôi Sao Chăm Chỉ',
    description: 'Một ngôi sao nhỏ làm sáng hồ sơ học tập của bạn.',
    price: 160,
    kind: RewardKind.title,
    symbol: RewardSymbol.star,
  ),
];

/// In-memory interaction preview. Never writes to scores, XP, storage or Supabase.
class RewardShopPreview extends ChangeNotifier {
  RewardShopPreview({required int initialBalance})
    : _balance = initialBalance < 0 ? 0 : initialBalance;
  int _balance;
  final Map<String, int> _inventory = {};
  String? _activeTitleId;
  List<RewardOffer> _offers = rewardOffers;
  int _currentStreak = 0;
  List<RewardOffer> get offers => _offers;
  int get currentStreak => _currentStreak;
  void applyState(RewardShopState state) {
    _balance = state.balance;
    _inventory
      ..clear()
      ..addAll(state.inventory);
    _activeTitleId = state.activeTitleId;
    _offers = state.offers;
    _currentStreak = state.currentStreak;
    notifyListeners();
  }

  int get balance => _balance;
  int ownedCount(String id) => _inventory[id] ?? 0;
  RewardOffer? get activeTitle {
    for (final offer in _offers) {
      if (offer.id == _activeTitleId) return offer;
    }
    return null;
  }

  RedemptionResult redeem(RewardOffer offer) {
    // Accept only an offer from this preview catalog.
    final item = rewardOffers.singleWhere((item) => item.id == offer.id);
    if (item.kind == RewardKind.title && ownedCount(item.id) > 0) {
      return RedemptionResult.alreadyOwned;
    }
    if (_balance < item.price) return RedemptionResult.insufficientPoints;
    _balance -= item.price;
    _inventory[item.id] = ownedCount(item.id) + item.quantity;
    if (item.kind == RewardKind.title) _activeTitleId = item.id;
    notifyListeners();
    return RedemptionResult.success;
  }

  void equip(String id) {
    final item = rewardOffers.singleWhere((offer) => offer.id == id);
    if (item.kind != RewardKind.title ||
        ownedCount(id) == 0 ||
        id == _activeTitleId) {
      return;
    }
    _activeTitleId = id;
    notifyListeners();
  }
}

/// Earned cosmetic/consumable currency; never derived from XP or total_score.
enum RewardSource {
  miniGame('mini_game', 15),
  ocrDocument('ocr_document', 10),
  ocrCards('ocr_cards', 10),
  dailyGoal('daily_goal', 5),
  checkin('checkin', 2),
  streakMilestone('streak_milestone', 5);

  const RewardSource(this.code, this.dailyCap);
  final String code;
  final int dailyCap;
  String get budget => switch (this) {
    ocrDocument || ocrCards => 'ocr',
    _ => code,
  };
  int points(int stars) => switch (this) {
    miniGame => stars,
    ocrDocument => 3,
    ocrCards || checkin => 2,
    dailyGoal || streakMilestone => 5,
  };
  bool get oncePerDay =>
      this == dailyGoal || this == checkin || this == streakMilestone;
}

enum RewardActionStatus {
  success,
  duplicate,
  dailyCap,
  insufficientPoints,
  alreadyOwned,
  locked,
  notOwned,
  invalidOffer,
  serverManaged,
}

@immutable
class RewardLedgerEntry {
  const RewardLedgerEntry({
    required this.key,
    required this.source,
    required this.day,
    required this.delta,
    this.offerId,
  });
  final String key;
  final String source;
  final String day;
  final int delta;
  final String? offerId;
  Map<String, dynamic> toJson() => {
    'key': key,
    'source': source,
    'day': day,
    'delta': delta,
    if (offerId != null) 'offer_id': offerId,
  };
  factory RewardLedgerEntry.fromJson(Map<String, dynamic> json) =>
      RewardLedgerEntry(
        key: json['key'] as String,
        source: json['source'] as String,
        day: json['day'] as String,
        delta: (json['delta'] as num).toInt(),
        offerId: json['offer_id'] as String?,
      );
}

@immutable
class RewardShopState {
  RewardShopState({
    required this.userId,
    this.balance = 0,
    Map<String, int> inventory = const {},
    this.activeTitleId,
    List<RewardLedgerEntry> ledger = const [],
    this.currentStreak = 0,
    this.isLocal = true,
    List<RewardOffer> offers = rewardOffers,
  }) : inventory = Map.unmodifiable(inventory),
       ledger = List.unmodifiable(ledger),
       offers = List.unmodifiable(offers);
  final String userId;
  final int balance;
  final Map<String, int> inventory;
  final String? activeTitleId;
  final List<RewardLedgerEntry> ledger;
  final int currentStreak;
  final bool isLocal;
  final List<RewardOffer> offers;
  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'balance': balance,
    'inventory': inventory,
    'active_title_id': activeTitleId,
    'ledger': ledger.map((entry) => entry.toJson()).toList(),
    'streak': currentStreak,
  };
  factory RewardShopState.fromJson(
    Map<String, dynamic> json, {
    required String userId,
    bool isLocal = true,
    List<RewardOffer> offers = rewardOffers,
  }) {
    if (json['user_id'] != userId) {
      throw const FormatException('Wallet owner mismatch');
    }
    final balance = (json['balance'] as num?)?.toInt() ?? 0;
    if (balance < 0) throw const FormatException('Negative wallet');
    return RewardShopState(
      userId: userId,
      balance: balance,
      inventory: Map<String, int>.from(json['inventory'] as Map? ?? {}),
      activeTitleId: json['active_title_id'] as String?,
      ledger: (json['ledger'] as List? ?? [])
          .map(
            (entry) => RewardLedgerEntry.fromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList(),
      currentStreak: (json['streak'] as num?)?.toInt() ?? 0,
      isLocal: isLocal,
      offers: offers,
    );
  }
}

class RewardShopAction {
  const RewardShopAction(this.status, this.state, {this.awardedPoints = 0});
  final RewardActionStatus status;
  final RewardShopState state;
  final int awardedPoints;
}
