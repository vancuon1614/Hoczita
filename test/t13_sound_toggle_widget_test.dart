import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/core/widgets/game_sound_toggle_button.dart';
import 'package:hoczita_app/features/game/utils/sudoku_generator.dart';
import 'package:hoczita_app/features/game/views/custom_ocr_game_hub_screen.dart';
import 'package:hoczita_app/features/game/views/sudoku_game_screen.dart';
import 'package:hoczita_app/features/game/views/sudoku_lobby_screen.dart';
import 'package:hoczita_app/features/game/services/sudoku_multiplayer_service.dart';
import 'package:hoczita_app/features/learn/models/custom_flashcard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channelName in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'flutter_tts',
    ]) {
      messenger.setMockMethodCallHandler(
        MethodChannel(channelName),
        (_) async => null,
      );
    }
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final args = call.arguments;
          final playerId = args is Map ? args['playerId']?.toString() : null;
          if (playerId != null && playerId.isNotEmpty) {
            messenger.setMockMethodCallHandler(
              MethodChannel('xyz.luan/audioplayers/events/$playerId'),
              (_) async => null,
            );
          }
        }
        return null;
      },
    );
    SupabaseService.instance.enableOfflineDemoMode();
    TtsService.instance.isEnabledNotifier.value = true;
  });

  testWidgets(
    'SudokuGameScreen renders GameSoundToggleButton and toggles TTS',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SudokuGameScreen(initialDifficulty: SudokuDifficulty.easy),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      final soundBtn = find.byType(GameSoundToggleButton);
      expect(soundBtn, findsOneWidget);
      expect(TtsService.instance.isEnabled, isTrue);
      expect(find.byTooltip('Tắt giọng đọc'), findsOneWidget);

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.tap(soundBtn);
      await tester.pump(const Duration(milliseconds: 100));

      expect(TtsService.instance.isEnabled, isFalse);
      expect(find.byTooltip('Bật giọng đọc'), findsOneWidget);

      // Unmount cleanly so internal game timer is cancelled.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'quick match enters the game after 15 second search and 3 second countdown',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: SudokuLobbyScreen())),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ghép tự động'));
      await tester.tap(find.text('Ghép tự động'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('15'), findsOneWidget);
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('Đấu với máy'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SudokuGameScreen), findsOneWidget);
      expect(find.text('Đấu với máy'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('Sudoku Vietnamese lobby and dialogs fit $size at $scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const SudokuLobbyScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Đấu trường Sudoku'), findsOneWidget);
        expect(find.text('Chế độ đấu trường'), findsOneWidget);
        expect(find.text('Ghép tự động'), findsOneWidget);
        expect(find.text('Mã mời'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(
          find.byType(DropdownButton<SudokuDifficulty>),
        );
        await tester.tap(find.byType(DropdownButton<SudokuDifficulty>));
        await tester.pumpAndSettle();
        for (final label in ['Dễ', 'Trung bình', 'Khó']) {
          expect(find.text(label), findsWidgets);
        }
        await tester.tap(find.text('Khó').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Nhập mã phòng'));
        await tester.tap(find.text('Nhập mã phòng'));
        await tester.pumpAndSettle();
        expect(find.text('Nhập mã 6 ký tự do bạn bè chia sẻ:'), findsOneWidget);
        expect(find.text('Mã phòng'), findsOneWidget);
        expect(find.text('Ví dụ: SK8921'), findsOneWidget);
        expect(find.text('Vào trận'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Hủy'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Ghép tự động'));
        await tester.tap(find.text('Ghép tự động'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Đang tìm đối thủ'), findsOneWidget);
        expect(find.byKey(const Key('sudoku-match-countdown')), findsOneWidget);
        expect(find.text('15'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('14'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Trở về'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tạo phòng'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Chưa thể kết nối'), findsOneWidget);
        expect(
          find.text('Phòng bạn bè cần kết nối mạng và tài khoản đăng nhập.'),
          findsOneWidget,
        );
        expect(find.text('Trở về'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Trở về'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Khó').last);
        expect(find.text('Luyện tập tự do (chơi đơn)'), findsOneWidget);
        expect(find.text('~26 ô gợi ý sẵn'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        // Let the existing offline room simulation finish after cancellation.
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'Sudoku Vietnamese controls and results fit $size at $scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final semantics = tester.ensureSemantics();
          // Use the existing puzzle injection to finish a deterministic game.
          final solution = SudokuGenerator.generate(
            SudokuDifficulty.easy,
          ).solution;
          final initial = solution.map((row) => row.toList()).toList();
          initial[0][0] = 0;
          final service = SudokuMultiplayerService()
            ..selectedDifficulty = SudokuDifficulty.easy
            ..currentPuzzle = SudokuPuzzle(
              initialBoard: initial,
              solution: solution,
              difficulty: SudokuDifficulty.easy,
            );
          addTearDown(service.dispose);
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: SudokuGameScreen(multiplayerService: service),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
          expect(find.text('Sudoku trí tuệ'), findsOneWidget);
          expect(find.byTooltip('Thoát ván chơi'), findsOneWidget);
          expect(find.bySemanticsLabel('Hàng 1, cột 1'), findsOneWidget);
          expect(find.bySemanticsLabel('Gợi ý, còn 3 lượt'), findsOneWidget);
          expect(find.bySemanticsLabel('Điền số 1'), findsOneWidget);
          await tester.tap(find.text('Ghi chú'));
          await tester.pump();
          expect(
            tester.getSemantics(find.bySemanticsLabel('Ghi chú')),
            matchesSemantics(
              label: 'Ghi chú',
              isButton: true,
              hasEnabledState: true,
              isEnabled: true,
              hasToggledState: true,
              isToggled: true,
              hasTapAction: true,
            ),
          );
          await tester.tap(find.byTooltip('Làm lại'));
          await tester.pumpAndSettle();
          expect(find.text('Chơi ván mới?'), findsOneWidget);
          expect(
            find.text('Tiến trình hiện tại sẽ bị xóa và tạo đề bài mới.'),
            findsOneWidget,
          );
          await tester.tap(find.text('Hủy'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Thoát ván chơi'));
          await tester.pumpAndSettle();
          expect(find.text('Thoát ván Sudoku?'), findsOneWidget);
          expect(find.text('Tiếp tục chơi'), findsOneWidget);
          expect(find.text('Thoát'), findsOneWidget);
          await tester.tap(find.text('Tiếp tục chơi'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Gợi ý'));
          await tester.pumpAndSettle();
          expect(find.text('XUẤT SẮC!'), findsOneWidget);
          expect(
            find.textContaining('Bạn đã hoàn thành bảng Sudoku Dễ'),
            findsOneWidget,
          );
          expect(find.text('Thời gian'), findsOneWidget);
          expect(find.text('Lỗi'), findsOneWidget);
          expect(find.text('Độ khó'), findsOneWidget);
          await tester.ensureVisible(find.text('Chơi ván mới').last);
          expect(find.text('Trang chủ'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          semantics.dispose();
        },
      );
    }
  }

  testWidgets(
    'CustomOcrGameHubScreen renders GameSoundToggleButton and toggles TTS',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime(2026, 12, 8);
      final cards = [
        CustomFlashcard(
          id: 'c1',
          userId: 'demo',
          documentId: 'doc_1',
          word: 'Apple',
          meaning: 'Quả táo',
          createdAt: now,
        ),
        CustomFlashcard(
          id: 'c2',
          userId: 'demo',
          documentId: 'doc_1',
          word: 'Banana',
          meaning: 'Quả chuối',
          createdAt: now,
        ),
        CustomFlashcard(
          id: 'c3',
          userId: 'demo',
          documentId: 'doc_1',
          word: 'Orange',
          meaning: 'Quả cam',
          createdAt: now,
        ),
        CustomFlashcard(
          id: 'c4',
          userId: 'demo',
          documentId: 'doc_1',
          word: 'Mango',
          meaning: 'Quả xoài',
          createdAt: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: CustomOcrGameHubScreen(
              documentTitle: 'Tài liệu mẫu',
              cards: cards,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      final soundBtn = find.byType(GameSoundToggleButton);
      expect(soundBtn, findsOneWidget);
      expect(TtsService.instance.isEnabled, isTrue);

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.tap(soundBtn);
      await tester.pump(const Duration(milliseconds: 100));

      expect(TtsService.instance.isEnabled, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
