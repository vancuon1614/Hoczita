import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';
import 'package:hoczita_app/features/game/models/game_question.dart';
import 'package:hoczita_app/features/game/views/multiple_choice_game_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    for (final channelName in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
      'flutter_tts',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channelName), (_) async {
            return null;
          });
    }
    SupabaseService.instance.enableOfflineDemoMode();
    TtsService.instance.isEnabledNotifier.value = true;
  });

  List<GameQuestion> buildMaxCardsQuestions() {
    return List.generate(
      10,
      (i) => const GameQuestion(
        prompt: 'Bên nào có tổng lớn hơn?',
        visualAsset: '🍎',
        leftValues: [199, 188, 95, 5],
        rightValues: [150, 140, 60, 40],
        comparisonLeft: '🍎 199 + 🍎 188 + 🍎 95 + 🍎 5',
        comparisonRight: '🍎 150 + 🍎 140 + 🍎 60 + 🍎 40',
        choices: ['Bên trái', 'Bên phải', 'Bằng nhau'],
        correctAnswer: 'Bên trái',
      ),
    );
  }

  for (final size in const [Size(360, 800), Size(390, 844)]) {
    testWidgets(
      'Chiếc Cân Toán Học renders cleanly with 4 cards per side on ${size.width.toInt()}x${size.height.toInt()}',
      (WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: MultipleChoiceGameScreen(
                gameName: 'comparison',
                gameTitle: 'Chiếc Cân Toán Học',
                questions: buildMaxCardsQuestions(),
                timeLimitInSeconds: 8,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));

        expect(tester.takeException(), isNull);
        expect(find.text('Chiếc Cân Toán Học'), findsOneWidget);
        expect(find.text('Bên trái'), findsOneWidget);
        expect(find.text('Bên phải'), findsOneWidget);
        expect(find.text('Bằng\nnhau'), findsOneWidget);
        expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);

        // Tap 'Bên trái' and verify no layout exception during tilt animation
        await tester.tap(find.text('Bên trái'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);

        // Unmount cleanly
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      },
    );
  }

  testWidgets('Chiếc Cân Toán Học plays all 10 questions to summary screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final questions = GameContent.getComparisonQuestions();
    expect(questions.length, 10);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MultipleChoiceGameScreen(
            gameName: 'comparison',
            gameTitle: 'Chiếc Cân Toán Học',
            questions: questions,
            timeLimitInSeconds: 8,
          ),
        ),
      ),
    );

    for (var i = 0; i < questions.length; i++) {
      // Wait for 300ms anti-spam unlock
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      final targetLabel = questions[i].correctAnswer == 'Bằng nhau'
          ? 'Bằng\nnhau'
          : questions[i].correctAnswer;
      await tester.tap(find.text(targetLabel));
      // Wait for answer feedback + transition to next question
      await tester.pump(const Duration(milliseconds: 1600));
    }

    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('10/10'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
