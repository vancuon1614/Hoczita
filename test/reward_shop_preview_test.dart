import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/rewards/models/reward_shop_preview.dart';

void main() {
  RewardOffer offer(String id) =>
      rewardOffers.singleWhere((item) => item.id == id);

  test('hint bundles debit a separate balance and add their quantities', () {
    final preview = RewardShopPreview(initialBalance: 332);
    addTearDown(preview.dispose);
    expect(preview.redeem(offer('math_hint')), RedemptionResult.success);
    expect(preview.balance, 302);
    expect(preview.ownedCount('math_hint'), 3);
    preview.redeem(offer('math_hint'));
    expect(preview.balance, 272);
    expect(preview.ownedCount('math_hint'), 6);
    final newSession = RewardShopPreview(initialBalance: 332);
    addTearDown(newSession.dispose);
    expect(newSession.balance, 332);
    expect(newSession.ownedCount('math_hint'), 0);
  });

  test(
    'titles cannot be charged twice and only owned titles can be equipped',
    () {
      final preview = RewardShopPreview(initialBalance: 332);
      addTearDown(preview.dispose);
      preview.equip('word_collector');
      expect(preview.activeTitle, isNull);
      preview.redeem(offer('little_mathematician'));
      expect(preview.activeTitle?.id, 'little_mathematician');
      expect(
        preview.redeem(offer('little_mathematician')),
        RedemptionResult.alreadyOwned,
      );
      expect(preview.balance, 212);
      preview.redeem(offer('word_collector'));
      expect(preview.balance, 62);
      preview.equip('little_mathematician');
      expect(preview.activeTitle?.id, 'little_mathematician');
      expect(preview.balance, 62);
    },
  );

  test('insufficient balance leaves wallet and inventory unchanged', () {
    final preview = RewardShopPreview(initialBalance: 29);
    addTearDown(preview.dispose);
    expect(
      preview.redeem(offer('math_hint')),
      RedemptionResult.insufficientPoints,
    );
    expect(preview.balance, 29);
    expect(preview.ownedCount('math_hint'), 0);
    expect(preview.activeTitle, isNull);
  });
}
