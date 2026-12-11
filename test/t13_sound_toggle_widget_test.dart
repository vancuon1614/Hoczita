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

  testWidgets('SudokuGameScreen renders GameSoundToggleButton and toggles TTS', (
    WidgetTester tester,
  ) async {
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

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.tap(soundBtn);
    await tester.pump(const Duration(milliseconds: 100));

    expect(TtsService.instance.isEnabled, isFalse);

    // Unmount cleanly so internal game timer is cancelled.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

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
