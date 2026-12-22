import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hoczita_app/core/widgets/mini_game_timer.dart';
import 'package:hoczita_app/core/providers/game_interaction_provider.dart';
import 'package:hoczita_app/features/game/views/daily_checkin_game_screen.dart';
import 'package:hoczita_app/features/learn/providers/checkin_provider.dart';

class _FixedCheckin extends CheckinNotifier {
  _FixedCheckin(this.dates);
  final Set<DateTime> dates;
  @override
  CheckinState build() => CheckinState(checkedDates: dates);
  void replaceDates(Set<DateTime> next) =>
      state = CheckinState(checkedDates: next);
}

void main() {
  var previousFonts = true;
  setUp(() {
    previousFonts = GoogleFonts.config.allowRuntimeFetching;
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  tearDown(() => GoogleFonts.config.allowRuntimeFetching = previousFonts);

  DateTime day(int offset) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + offset);
  }

  Set<DateTime> history() => {
    // An old seven-day record must not replace the current two-day chain.
    for (var offset = -30; offset <= -24; offset++) day(offset),
    day(-2), day(-1),
  };
  Widget app(_FixedCheckin notifier, {double scale = 1}) => ProviderScope(
    overrides: [checkinProvider.overrideWith(() => notifier)],
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: const EdgeInsets.only(top: 24, bottom: 16),
          textScaler: TextScaler.linear(scale),
        ),
        child: child!,
      ),
      home: const DailyCheckinGameScreen(),
    ),
  );
  String mark(WidgetTester tester, int row, int col) => tester
      .widget<Semantics>(find.byKey(Key('daily-cell-$row-$col')))
      .properties
      .value!;
  String queenCount(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('daily-queen-count'))).data!;
  Future<void> tapCell(WidgetTester tester, int row, int col) async {
    await tester.tap(find.byKey(Key('daily-cell-$row-$col')));
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  }

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('Daily Checkin fits $size at scale $scale without hints', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(app(_FixedCheckin(history()), scale: scale));
        await tester.pump();
        expect(find.text('Daily Checkin'), findsOneWidget);
        expect(find.text('Gợi ý'), findsNothing);
        expect(find.byIcon(Icons.lightbulb_rounded), findsNothing);
        expect(find.byType(GameCountUpTimer), findsOneWidget);
        final timer = tester.widget<GameCountUpTimer>(
          find.byType(GameCountUpTimer),
        );
        expect(
          timer.bgColor,
          isNull,
          reason: 'Keep the shared timer defaults.',
        );
        expect(timer.borderColor, isNull);
        expect(timer.textColor, isNull);
        final streak = tester.widget<Text>(
          find.byKey(const Key('daily-current-streak')),
        );
        expect(streak.data, 'Điểm danh: 2');
        expect(streak.style!.color, const Color(0xFFB91C1C));
        expect(
          tester
              .widget<Icon>(find.byKey(const Key('daily-streak-flame')))
              .color,
          streak.style!.color,
        );
        final gridSize = DateTime.now().weekday >= DateTime.saturday ? 9 : 7;
        expect(queenCount(tester), 'Vương miện: 0/$gridSize');
        final board = find.byKey(const Key('daily-queens-board'));
        final boardRect = tester.getRect(board);
        expect(boardRect.width, closeTo(boardRect.height, 0.01));
        expect(boardRect.left, greaterThanOrEqualTo(16));
        expect(boardRect.right, lessThanOrEqualTo(size.width - 16));
        final cells = find.descendant(
          of: board,
          matching: find.byType(AnimatedContainer),
        );
        expect(cells, findsNWidgets(gridSize * gridSize));
        final colors = tester
            .widgetList<AnimatedContainer>(cells)
            .map((cell) => (cell.decoration as BoxDecoration).color)
            .toSet();
        expect(
          colors,
          containsAll(const [
            Color(0xFFE7D1FA),
            Color(0xFFAFE1F8),
            Color(0xFF9CEECF),
          ]),
        );
        final undo = find.byKey(const Key('daily-undo'));
        final reset = find.byKey(const Key('daily-reset'));
        expect(tester.getSize(undo), tester.getSize(reset));
        for (final button in [undo, reset]) {
          final bounds = tester.getRect(button);
          expect(bounds.left, greaterThanOrEqualTo(16));
          expect(bounds.right, lessThanOrEqualTo(size.width - 16));
          expect(bounds.bottom, lessThanOrEqualTo(size.height - 16 + 0.01));
          expect(bounds.height, greaterThanOrEqualTo(48));
        }
        expect(tester.takeException(), isNull);
        final toggle = find.byKey(const Key('daily-rules-toggle'));
        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await tester.pump();
        expect(find.byKey(const Key('daily-rules-content')), findsNothing);
        await tester.tap(toggle);
        await tester.pump();
        expect(find.byKey(const Key('daily-rules-content')), findsOneWidget);
        await close(tester);
      });
    }
  }

  testWidgets('leaving the screen clears active-game state safely', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [checkinProvider.overrideWith(() => _FixedCheckin({}))],
    );
    final showGame = ValueNotifier(true);
    addTearDown(container.dispose);
    addTearDown(showGame.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: showGame,
            builder: (_, visible, _) => visible
                ? const DailyCheckinGameScreen()
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(container.read(isGameActiveProvider), isTrue);
    showGame.value = false;
    await tester.pump();
    await tester.pump();
    expect(container.read(isGameActiveProvider), isFalse);
    await close(tester);
  });

  testWidgets(
    'current streak is reactive, counts today, and never borrows an old record',
    (tester) async {
      final notifier = _FixedCheckin(history());
      await tester.pumpWidget(app(notifier));
      await tester.pump();
      Text streak() =>
          tester.widget<Text>(find.byKey(const Key('daily-current-streak')));
      expect(streak().data, 'Điểm danh: 2');
      notifier.replaceDates({...history(), day(0)});
      await tester.pump();
      expect(streak().data, 'Điểm danh: 3');
      notifier.replaceDates({
        for (var offset = -30; offset <= -24; offset++) day(offset),
      });
      await tester.pump();
      expect(streak().data, 'Điểm danh: 0');
      await close(tester);
    },
  );

  testWidgets(
    'single/double taps keep the same marks and Undo restores the previous move',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app(_FixedCheckin({})));
      await tester.pump();
      final undo = find.byKey(const Key('daily-undo'));
      expect(tester.widget<OutlinedButton>(undo).onPressed, isNull);
      await tapCell(tester, 0, 0);
      expect(mark(tester, 0, 0), 'Đánh dấu X');
      await tapCell(tester, 0, 0);
      expect(mark(tester, 0, 0), 'Vương miện');
      expect(queenCount(tester), contains('1/'));
      await tester.tap(undo);
      await tester.pump();
      expect(mark(tester, 0, 0), 'Đánh dấu X');
      await tester.tap(undo);
      await tester.pump();
      expect(mark(tester, 0, 0), 'Trống');
      expect(tester.widget<OutlinedButton>(undo).onPressed, isNull);
      final cell = find.byKey(const Key('daily-cell-1-1'));
      await tester.tap(cell);
      await tester.pump(const Duration(milliseconds: 70));
      await tester.tap(cell);
      await tester.pump(const Duration(milliseconds: 200));
      expect(mark(tester, 1, 1), 'Vương miện');
      await tester.tap(undo);
      await tester.pump();
      expect(mark(tester, 1, 1), 'Trống');
      await close(tester);
    },
  );

  testWidgets(
    'Reset clears marks/history, keeps the puzzle and does not reset score time',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app(_FixedCheckin(history())));
      await tester.pump();
      final reset = find.byKey(const Key('daily-reset'));
      expect(tester.widget<OutlinedButton>(reset).onPressed, isNull);
      final regionsBefore = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byKey(const Key('daily-queens-board')),
              matching: find.byType(Semantics),
            ),
          )
          .map((cell) => cell.properties.label)
          .toList();
      await tapCell(tester, 0, 0);
      await tapCell(tester, 0, 1);
      await tester.pump(const Duration(seconds: 3));
      final seconds = tester
          .widget<GameCountUpTimer>(find.byType(GameCountUpTimer))
          .elapsedSeconds!;
      expect(seconds, greaterThanOrEqualTo(3));
      await tester.tap(reset);
      await tester.pump();
      expect(mark(tester, 0, 0), 'Trống');
      expect(mark(tester, 0, 1), 'Trống');
      expect(queenCount(tester), contains('0/'));
      expect(tester.widget<OutlinedButton>(reset).onPressed, isNull);
      expect(
        tester
            .widget<OutlinedButton>(find.byKey(const Key('daily-undo')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<GameCountUpTimer>(find.byType(GameCountUpTimer))
            .elapsedSeconds,
        seconds,
      );
      final regionsAfter = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byKey(const Key('daily-queens-board')),
              matching: find.byType(Semantics),
            ),
          )
          .map((cell) => cell.properties.label)
          .toList();
      expect(regionsAfter, regionsBefore);
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester
            .widget<GameCountUpTimer>(find.byType(GameCountUpTimer))
            .elapsedSeconds,
        seconds + 1,
      );
      expect(find.text('Điểm danh: 2'), findsOneWidget);
      await close(tester);
    },
  );
}
