import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/supabase_service.dart';
import '../../learn/views/widgets/checkin_logic.dart';
import '../models/reward_shop_preview.dart';

class RewardShopException implements Exception {
  const RewardShopException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Authenticated client operations only. Minting RPC is intentionally absent.
abstract class RewardShopRemote {
  Future<RewardShopState> load(String userId);
  Future<RewardShopAction> redeem(String userId, String offerId, String key);
  Future<RewardShopAction> equip(String userId, String offerId);
}

class _SupabaseRewardShopRemote implements RewardShopRemote {
  final _db = SupabaseService.instance;
  @override
  Future<RewardShopState> load(String userId) async {
    final profile = await _db.client
        .from('profiles')
        .select('reward_points,active_title_id')
        .eq('id', userId)
        .single();
    final catalog = await _db.client
        .from('reward_catalog')
        .select()
        .eq('enabled', true)
        .order('sort_order');
    final inventory = await _db.client
        .from('user_reward_inventory')
        .select('offer_id,quantity')
        .eq('user_id', userId);
    final dates = await _db.getCheckinDates();
    return RewardShopState(
      userId: userId,
      balance: (profile['reward_points'] as num).toInt(),
      activeTitleId: profile['active_title_id'] as String?,
      inventory: {
        for (final row in inventory)
          row['offer_id'] as String: (row['quantity'] as num).toInt(),
      },
      currentStreak: CheckinLogic.calculateStreak(
        dates,
        RewardShopService.today(),
      ),
      isLocal: false,
      offers: catalog.map((row) => RewardOffer.fromJson(row)).toList(),
    );
  }

  RewardShopAction _parse(dynamic response, String userId) {
    final data = Map<String, dynamic>.from(response as Map);
    final state = Map<String, dynamic>.from(data['state'] as Map);
    return RewardShopAction(
      RewardActionStatus.values.byName(data['status'] as String),
      RewardShopState.fromJson(
        state,
        userId: userId,
        isLocal: false,
        offers: (state['offers'] as List)
            .map(
              (row) =>
                  RewardOffer.fromJson(Map<String, dynamic>.from(row as Map)),
            )
            .toList(),
      ),
    );
  }

  @override
  Future<RewardShopAction> redeem(
    String userId,
    String offerId,
    String key,
  ) async => _parse(
    await _db.client.rpc(
      'redeem_reward_offer',
      params: {'p_offer_id': offerId, 'p_idempotency_key': key},
    ),
    userId,
  );
  @override
  Future<RewardShopAction> equip(String userId, String offerId) async => _parse(
    await _db.client.rpc('equip_reward_title', params: {'p_offer_id': offerId}),
    userId,
  );
}

class RewardShopService {
  RewardShopService({
    String? Function()? userIdProvider,
    bool Function()? onlineProvider,
    DateTime Function()? nowProvider,
    Future<Set<DateTime>> Function()? checkedDatesProvider,
    RewardShopRemote? remote,
  }) : _userId = userIdProvider ?? _defaultUserId,
       _online = onlineProvider ?? _defaultOnline,
       _now = nowProvider ?? DateTime.now,
       _dates =
           checkedDatesProvider ?? SupabaseService.instance.getCheckinDates,
       _remote = remote ?? _SupabaseRewardShopRemote();

  static final instance = RewardShopService();
  static final Map<String, Future<void>> _queues = {};
  static int _counter = 0;
  static final _random = Random.secure();
  final String? Function() _userId;
  final bool Function() _online;
  final DateTime Function() _now;
  final Future<Set<DateTime>> Function() _dates;
  final RewardShopRemote _remote;
  final Set<String> _localFallbackOwners = {};

  static String? _defaultUserId() {
    final db = SupabaseService.instance;
    return db.isOfflineDemoMode
        ? 'demo_student'
        : db.client.auth.currentUser?.id;
  }

  static bool _defaultOnline() {
    final db = SupabaseService.instance;
    return !db.isOfflineDemoMode && db.client.auth.currentUser != null;
  }

  // Align the reset day with the SQL economy, independently of phone timezone.
  static DateTime today([DateTime? now]) {
    final vietnam = (now ?? DateTime.now()).toUtc().add(
      const Duration(hours: 7),
    );
    return DateTime(vietnam.year, vietnam.month, vietnam.day);
  }

  static String dayKey(DateTime now) =>
      today(now).toIso8601String().substring(0, 10);
  static String localCacheKey(String userId) =>
      'reward_shop_local_v1:${Uri.encodeComponent(userId)}';
  static String remoteCacheKey(String userId) =>
      'reward_shop_remote_v1:${Uri.encodeComponent(userId)}';
  String newRedemptionKey() =>
      'redeem_${_now().microsecondsSinceEpoch}_${_counter++}_${_random.nextInt(1 << 32)}';
  String get currentUserId => _userId() ?? 'guest';

  void _checkOwner(String userId) {
    if (currentUserId != userId) {
      throw const RewardShopException('Tài khoản đã đổi. Hãy mở lại cửa hàng.');
    }
  }

  Future<T> _serial<T>(Future<T> Function(String userId) work) {
    final userId = currentUserId;
    final previous = _queues[userId];
    final complete = Completer<void>();
    _queues[userId] = complete.future;
    return (() async {
      try {
        if (previous != null) await previous;
        _checkOwner(userId);
        return await work(userId);
      } finally {
        complete.complete();
        if (identical(_queues[userId], complete.future)) _queues.remove(userId);
      }
    })();
  }

  bool _connectionFailure(Object error) =>
      error is SocketException ||
      error is TimeoutException ||
      error is http.ClientException;

  Future<RewardShopState> _local(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    _checkOwner(userId);
    var stored = RewardShopState(userId: userId);
    try {
      final raw = prefs.getString(localCacheKey(userId));
      if (raw != null) {
        stored = RewardShopState.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
          userId: userId,
        );
      }
    } on FormatException {
      throw const RewardShopException(
        'Ví trên thiết bị không hợp lệ. Hãy liên hệ hỗ trợ.',
      );
    }
    final dates = await _dates();
    _checkOwner(userId);
    return RewardShopState(
      userId: userId,
      balance: stored.balance,
      inventory: stored.inventory,
      activeTitleId: stored.activeTitleId,
      ledger: stored.ledger,
      currentStreak: CheckinLogic.calculateStreak(dates, today(_now())),
    );
  }

  Future<void> _save(RewardShopState state) async {
    _checkOwner(state.userId);
    final prefs = await SharedPreferences.getInstance();
    _checkOwner(state.userId);
    final key = state.isLocal
        ? localCacheKey(state.userId)
        : remoteCacheKey(state.userId);
    if (!await prefs.setString(key, jsonEncode(state.toJson()))) {
      throw const RewardShopException('Chưa lưu được ví điểm. Hãy thử lại.');
    }
    _checkOwner(state.userId);
  }

  Future<RewardShopState> _load(String userId) async {
    if (_online()) {
      try {
        final state = await _remote.load(userId);
        _checkOwner(userId);
        if (state.userId != userId || state.isLocal) {
          throw const RewardShopException('Dữ liệu ví không hợp lệ.');
        }
        await _save(state);
        _localFallbackOwners.remove(userId);
        return state;
      } catch (error) {
        if (!_connectionFailure(error)) rethrow;
        _localFallbackOwners.add(userId);
      }
    }
    // Never copy server balance into the spendable offline/demo wallet.
    return _local(userId);
  }

  Future<RewardShopState> load() => _serial(_load);

  String _pendingKey(String userId) =>
      'reward_shop_pending_v1:${Uri.encodeComponent(userId)}';
  Future<String> _claimPending(
    String userId,
    String offerId,
    String requested,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    _checkOwner(userId);
    final pending = Map<String, dynamic>.from(
      jsonDecode(prefs.getString(_pendingKey(userId)) ?? '{}') as Map,
    );
    final key = pending[offerId] as String? ?? requested;
    pending[offerId] = key;
    if (!await prefs.setString(_pendingKey(userId), jsonEncode(pending))) {
      throw const RewardShopException(
        'Chưa lưu được mã giao dịch. Hãy thử lại.',
      );
    }
    _checkOwner(userId);
    return key;
  }

  Future<void> _clearPending(String userId, String offerId) async {
    final prefs = await SharedPreferences.getInstance();
    _checkOwner(userId);
    final pending = Map<String, dynamic>.from(
      jsonDecode(prefs.getString(_pendingKey(userId)) ?? '{}') as Map,
    );
    pending.remove(offerId);
    if (!await prefs.setString(_pendingKey(userId), jsonEncode(pending))) {
      throw const RewardShopException(
        'Chưa cập nhật được giao dịch. Hãy thử lại.',
      );
    }
  }

  /// Online rewards must be granted by a trusted backend, never by this client.
  /// Automatic learning/game hooks are deliberately outside T-73.
  Future<RewardShopAction> grantRewardPoints(
    RewardSource source, {
    required String eventId,
    int stars = 1,
  }) => _serial((userId) async {
    if (eventId.trim().isEmpty ||
        eventId.length > 128 ||
        (source == RewardSource.miniGame && (stars < 1 || stars > 3))) {
      throw ArgumentError('Invalid reward event');
    }
    if (_online() && !_localFallbackOwners.contains(userId)) {
      return RewardShopAction(
        RewardActionStatus.serverManaged,
        await _load(userId),
      );
    }
    final state = await _local(userId);
    final day = dayKey(_now());
    final key = source.oncePerDay
        ? '${source.code}:$day'
        : '${source.code}:$eventId';
    if (state.ledger.any((entry) => entry.key == key)) {
      return RewardShopAction(RewardActionStatus.duplicate, state);
    }
    final dates = await _dates();
    _checkOwner(userId);
    final checkedToday = dates.any(
      (date) => DateTime(date.year, date.month, date.day) == today(_now()),
    );
    if ((source == RewardSource.checkin && !checkedToday) ||
        (source == RewardSource.streakMilestone &&
            (!checkedToday ||
                state.currentStreak < 7 ||
                state.currentStreak % 7 != 0))) {
      return RewardShopAction(RewardActionStatus.locked, state);
    }
    final entries = [...state.ledger];
    int award(RewardSource faucet, String eventKey, int desired) {
      if (entries.any((entry) => entry.key == eventKey)) return 0;
      final budgetSources = RewardSource.values
          .where((s) => s.budget == faucet.budget)
          .map((s) => s.code)
          .toSet();
      final used = entries
          .where(
            (entry) =>
                entry.day == day &&
                budgetSources.contains(entry.source) &&
                entry.delta > 0,
          )
          .fold<int>(0, (total, entry) => total + entry.delta);
      final amount = min(desired, max(0, faucet.dailyCap - used));
      entries.add(
        RewardLedgerEntry(
          key: eventKey,
          source: faucet.code,
          day: day,
          delta: amount,
        ),
      );
      return amount;
    }

    var earned = award(source, key, source.points(stars));
    if (source == RewardSource.checkin &&
        state.currentStreak >= 7 &&
        state.currentStreak % 7 == 0) {
      earned += award(RewardSource.streakMilestone, 'streak_milestone:$day', 5);
    }
    final next = RewardShopState(
      userId: userId,
      balance: state.balance + earned,
      inventory: state.inventory,
      activeTitleId: state.activeTitleId,
      currentStreak: state.currentStreak,
      ledger: entries,
    );
    await _save(next);
    return RewardShopAction(
      earned == 0 ? RewardActionStatus.dailyCap : RewardActionStatus.success,
      next,
      awardedPoints: earned,
    );
  });

  Future<RewardShopAction> redeem(
    String offerId, {
    required String idempotencyKey,
  }) => _serial((userId) async {
    if (idempotencyKey.trim().isEmpty || idempotencyKey.length > 200) {
      throw ArgumentError('Invalid redemption key');
    }
    if (_online() && !_localFallbackOwners.contains(userId)) {
      try {
        final key = await _claimPending(userId, offerId, idempotencyKey);
        final action = await _remote.redeem(userId, offerId, key);
        _checkOwner(userId);
        if (action.state.userId != userId || action.state.isLocal) {
          throw const RewardShopException('Dữ liệu ví không hợp lệ.');
        }
        await _save(action.state);
        await _clearPending(userId, offerId);
        return action;
      } catch (error) {
        // A timeout may follow a committed transaction. Never spend locally on
        // an ambiguous remote result; the SAME key must be retried online.
        if (_connectionFailure(error)) {
          throw const RewardShopException(
            'Chưa xác nhận được giao dịch. Hãy kết nối lại và thử lại.',
          );
        }
        rethrow;
      }
    }
    final state = await _local(userId);
    for (final entry in state.ledger.where(
      (entry) => entry.key == idempotencyKey,
    )) {
      if (entry.source != 'redemption' || entry.offerId != offerId) {
        throw const RewardShopException(
          'Mã giao dịch đã được dùng cho thao tác khác.',
        );
      }
      return RewardShopAction(RewardActionStatus.duplicate, state);
    }
    final offer = rewardOffers
        .where((offer) => offer.id == offerId)
        .firstOrNull;
    if (offer == null) {
      return RewardShopAction(RewardActionStatus.invalidOffer, state);
    }
    final owned = state.inventory[offerId] ?? 0;
    if (offer.kind == RewardKind.title && owned > 0) {
      return RewardShopAction(RewardActionStatus.alreadyOwned, state);
    }
    if (state.currentStreak < offer.minimumStreak) {
      return RewardShopAction(RewardActionStatus.locked, state);
    }
    if (state.balance < offer.price) {
      return RewardShopAction(RewardActionStatus.insufficientPoints, state);
    }
    final next = RewardShopState(
      userId: userId,
      balance: state.balance - offer.price,
      inventory: {...state.inventory, offerId: owned + offer.quantity},
      activeTitleId: offer.kind == RewardKind.title
          ? offerId
          : state.activeTitleId,
      currentStreak: state.currentStreak,
      ledger: [
        ...state.ledger,
        RewardLedgerEntry(
          key: idempotencyKey,
          source: 'redemption',
          day: dayKey(_now()),
          delta: -offer.price,
          offerId: offerId,
        ),
      ],
    );
    await _save(next);
    return RewardShopAction(RewardActionStatus.success, next);
  });

  Future<RewardShopAction> equip(String offerId) => _serial((userId) async {
    if (_online() && !_localFallbackOwners.contains(userId)) {
      final action = await _remote.equip(userId, offerId);
      _checkOwner(userId);
      if (action.state.userId != userId || action.state.isLocal) {
        throw const RewardShopException('Dữ liệu ví không hợp lệ.');
      }
      await _save(action.state);
      return action;
    }
    final state = await _local(userId);
    final offer = rewardOffers
        .where((offer) => offer.id == offerId)
        .firstOrNull;
    if (offer?.kind != RewardKind.title ||
        (state.inventory[offerId] ?? 0) < 1) {
      return RewardShopAction(RewardActionStatus.notOwned, state);
    }
    final next = RewardShopState(
      userId: userId,
      balance: state.balance,
      inventory: state.inventory,
      ledger: state.ledger,
      activeTitleId: offerId,
      currentStreak: state.currentStreak,
    );
    await _save(next);
    return RewardShopAction(RewardActionStatus.success, next);
  });
}
