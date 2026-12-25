import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/xp_service.dart';
import 'package:hoczita_app/core/theme/app_theme.dart';
import 'package:hoczita_app/features/profile/views/profile_tab.dart';
import 'package:hoczita_app/features/rewards/views/reward_shop_widgets.dart';
import 'package:hoczita_app/features/rewards/models/reward_shop_preview.dart';
import 'package:hoczita_app/features/rewards/views/reward_shop_screen.dart';
import 'package:hoczita_app/features/rewards/services/reward_shop_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final path = Platform.environment['LEARNING_PATH_FONT'];
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    for (final family in [
      'Baloo2_regular',
      'Baloo2_medium',
      'Baloo2_semiBold',
      'Baloo2_bold',
      'Baloo2_extraBold',
    ]) {
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SupabaseService.instance.enableOfflineDemoMode();
  });
  Future<void> showShop(
    WidgetTester tester,
    RewardShopPreview preview, {
    Size size = const Size(390, 844),
    double scale = 1,
    RewardShopService? service,
  }) async {
    SharedPreferences.setMockInitialValues({
      RewardShopService.localCacheKey('demo_student'): jsonEncode(
        RewardShopState(
          userId: 'demo_student',
          balance: preview.balance,
        ).toJson(),
      ),
    });
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: RepaintBoundary(
          key: const Key('shop-capture'),
          child: RewardShopScreen(
            preview: preview,
            onClose: () {},
            service: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('store fits $size at text scale $scale and filters titles', (
        tester,
      ) async {
        final preview = RewardShopPreview(initialBalance: 332);
        addTearDown(preview.dispose);
        await showShop(tester, preview, size: size, scale: scale);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.byKey(const Key('reward-filter-2')));
        await tester.tap(find.byKey(const Key('reward-filter-2')));
        await tester.pumpAndSettle();
        expect(find.text('Gợi ý giải Toán (x3)'), findsNothing);
        await tester.scrollUntilVisible(find.text('Ngôi Sao Chăm Chỉ'), 250);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final days in [6, 7]) {
    testWidgets(
      'streak title has an explicit seven-day requirement at $days days',
      (tester) async {
        final preview = RewardShopPreview(initialBalance: 250);
        addTearDown(preview.dispose);
        final now = DateTime.utc(2026, 12, 25, 3);
        final today = RewardShopService.today(now);
        final service = RewardShopService(
          userIdProvider: () => 'demo_student',
          onlineProvider: () => false,
          nowProvider: () => now,
          checkedDatesProvider: () async => {
            for (var i = 0; i < days; i++) today.subtract(Duration(days: i)),
          },
        );
        await showShop(
          tester,
          preview,
          service: service,
          size: const Size(360, 640),
          scale: 1.3,
        );
        await tester.tap(find.byKey(const Key('reward-filter-2')));
        await tester.pumpAndSettle();
        final redeem = find.byKey(const Key('redeem-streak_warrior'));
        await tester.scrollUntilVisible(redeem, 250);
        await tester.pumpAndSettle();
        expect(
          find.text('Mở khóa khi chuỗi điểm danh đạt ít nhất 7 ngày.'),
          findsOneWidget,
        );
        expect(
          tester.widget<OutlinedButton>(redeem).onPressed,
          days == 6 ? isNull : isNotNull,
        );
        if (days == 7) {
          await tester.tap(redeem);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('confirm-reward')));
          await tester.pumpAndSettle();
          expect((await service.load()).activeTitleId, 'streak_warrior');
          expect(preview.balance, 50);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'changing account during confirmation cannot spend either wallet',
    (tester) async {
      var user = 'demo_student';
      final preview = RewardShopPreview(initialBalance: 100);
      addTearDown(preview.dispose);
      final service = RewardShopService(
        userIdProvider: () => user,
        onlineProvider: () => false,
        checkedDatesProvider: () async => {},
      );
      await showShop(tester, preview, service: service);
      final buy = find.byKey(const Key('redeem-math_hint'));
      await tester.ensureVisible(buy);
      await tester.tap(buy);
      await tester.pumpAndSettle();
      user = 'another-account';
      await tester.tap(find.byKey(const Key('confirm-reward')));
      await tester.pumpAndSettle();
      expect(
        find.text('Tài khoản đã đổi. Hãy mở lại cửa hàng.'),
        findsOneWidget,
      );
      expect((await service.load()).balance, 0);
      user = 'demo_student';
      expect((await service.load()).balance, 100);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cancel preserves wallet, confirming persists the hint bundle', (
    tester,
  ) async {
    final preview = RewardShopPreview(initialBalance: 332);
    addTearDown(preview.dispose);
    await showShop(tester, preview);
    final buy = find.byKey(const Key('redeem-math_hint'));
    await tester.ensureVisible(buy);
    await tester.tap(buy);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(preview.balance, 332);
    await tester.tap(buy);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-reward')));
    await tester.pumpAndSettle();
    expect(preview.balance, 302);
    expect(preview.ownedCount('math_hint'), 3);
    expect(find.text('Đang có 3 lượt'), findsOneWidget);
    final stored = await RewardShopService.instance.load();
    expect(stored.balance, 302);
    expect(stored.inventory['math_hint'], 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'profile opens the store and preserves real points, XP and navigation',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        RewardShopService.localCacheKey('demo_student'): jsonEncode(
          RewardShopState(userId: 'demo_student', balance: 280).toJson(),
        ),
      });
      final db = SupabaseService.instance;
      db.enableOfflineDemoMode();
      await XpService.instance.loadXp();
      final pointsBefore = await db.getTotalScore();
      final xpBefore = XpService.instance.notifier.value.xp;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: ProfileTab(),
              bottomNavigationBar: SizedBox(
                height: 70,
                child: Text('Thanh điều hướng'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-reward-shop')));
      await tester.pumpAndSettle();
      expect(find.byType(RewardShopScreen), findsOneWidget);
      expect(find.text('Thanh điều hướng'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('reward-filter-2')));
      await tester.tap(find.byKey(const Key('reward-filter-2')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('redeem-little_mathematician')),
      );
      await tester.tap(find.byKey(const Key('redeem-little_mathematician')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-reward')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byTooltip('Quay lại hồ sơ'), -300);
      await tester.tap(find.byTooltip('Quay lại hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.byType(RewardShopScreen), findsNothing);
      expect(find.byType(RewardTitleChip), findsWidgets);
      expect(await db.getTotalScore(), pointsBefore);
      expect(XpService.instance.notifier.value.xp, xpBefore);
      await tester.tap(find.byKey(const Key('open-reward-shop')));
      await tester.pumpAndSettle();
      expect(find.text('160 điểm'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(RewardShopScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  if (Platform.environment['CAPTURE_REWARD_SHOP'] case final path?) {
    testWidgets('capture store for visual review', (tester) async {
      final preview = RewardShopPreview(initialBalance: 332);
      addTearDown(preview.dispose);
      await showShop(tester, preview);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('shop-capture')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(path);
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
