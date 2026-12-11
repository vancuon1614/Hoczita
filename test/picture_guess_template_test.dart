import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/game/models/game_question.dart';
import 'package:hoczita_app/features/game/views/multiple_choice_game_screen.dart';

void main() {
  final sampleQuestions = [
    GameQuestion(
      prompt: 'What animal is this?',
      visualAsset: '🐱',
      choices: const ['Cat', 'Dog', 'Bird', 'Fish'],
      correctAnswer: 'Cat',
    ),
    GameQuestion(
      prompt: 'What fruit is this?',
      visualAsset: '🍎',
      choices: const ['Apple', 'Banana', 'Orange', 'Grape'],
      correctAnswer: 'Apple',
    ),
  ];

  testWidgets(
    'Picture Guess follows template.html with single lower speaker, Hint + Submit dock, and resets ON on replay',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: MultipleChoiceGameScreen(
              gameName: 'picture_guess',
              gameTitle: 'Picture Guess',
              questions: sampleQuestions,
              timeLimitInSeconds: 10,
            ),
          ),
        ),
      );
      await tester.pump();

      // Template elements: EN badge, no redundant progress bar, clue card, clue tag, 2x2 options grid, Hint & Submit dock
      expect(find.text('EN'), findsOneWidget);
      expect(find.byKey(const Key('picture-guess-progress-bar')), findsNothing);
      expect(find.byKey(const Key('picture-guess-clue-card')), findsOneWidget);
      expect(find.byKey(const Key('picture-guess-options-grid')), findsOneWidget);
      expect(find.text('CHOOSE THE CORRECT WORD'), findsOneWidget);
      expect(find.text('VOCABULARY'), findsOneWidget);

      // Exactly 1 speaker icon (the lower one inside clue card) and default ON
      expect(find.byKey(const Key('picture-guess-speaker-button')), findsOneWidget);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      expect(find.byIcon(Icons.volume_off_rounded), findsNothing);

      // Speaker tucked tightly to right edge of clue card, prompt balanced between top row and image
      final cardRect = tester.getRect(find.byKey(const Key('picture-guess-clue-card')));
      final speakerRect = tester.getRect(find.byKey(const Key('picture-guess-speaker-button')));
      final promptRect = tester.getRect(find.byKey(const Key('picture-guess-prompt-text')));
      final imageRect = tester.getRect(find.byKey(const Key('picture-guess-image')));
      expect(cardRect.right - speakerRect.right, lessThanOrEqualTo(12));
      expect((promptRect.top - speakerRect.bottom - (imageRect.top - promptRect.bottom)).abs(), lessThanOrEqualTo(2));
      expect(promptRect.center.dx, closeTo(cardRect.center.dx, 4));

      // Hint toggles topic label
      await tester.tap(find.byKey(const Key('picture-guess-hint-button')));
      await tester.pump();
      expect(find.text('TOPIC: ANIMALS'), findsOneWidget);

      // Tap speaker to mute -> turns to crossed-out speaker icon
      await tester.tap(find.byKey(const Key('picture-guess-speaker-button')));
      await tester.pump();
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
      expect(find.byIcon(Icons.volume_up_rounded), findsNothing);

      // Submit button disabled before selecting an option
      final submitFinder = find.byKey(const Key('picture-guess-submit-button'));
      expect(tester.widget<ElevatedButton>(submitFinder).onPressed, isNull);

      // Wait anti-spam buffer, select option (does not advance until Submit is tapped)
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.byKey(const Key('picture-guess-option-0')));
      await tester.pump();
      expect(find.text('What animal is this?'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(submitFinder).onPressed, isNotNull);

      // Tap Submit -> advances to Q2, speaker stays muted, hint resets to VOCABULARY
      await tester.tap(submitFinder);
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text('What fruit is this?'), findsOneWidget);
      expect(find.text('VOCABULARY'), findsOneWidget);
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);

      // Finish Q2 -> opens Summary report; tap question 1 detail -> prompt must be above image
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.byKey(const Key('picture-guess-option-0')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('picture-guess-submit-button')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      final q1Cell = find.text('1').last;
      await tester.ensureVisible(q1Cell);
      await tester.tap(q1Cell);
      await tester.pump(const Duration(milliseconds: 300));
      final detailPromptRect = tester.getRect(find.byKey(const Key('report-detail-prompt')));
      final detailImageRect = tester.getRect(find.byKey(const Key('picture-guess-image')));
      expect(detailPromptRect.bottom, lessThan(detailImageRect.top));
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump(const Duration(milliseconds: 300));

      // Replay (new round) -> speaker resets back to ON by default
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: MultipleChoiceGameScreen(
              key: const ValueKey('replay-round'),
              gameName: 'picture_guess',
              gameTitle: 'Picture Guess',
              questions: sampleQuestions,
              timeLimitInSeconds: 10,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      expect(find.byIcon(Icons.volume_off_rounded), findsNothing);
    },
  );

  testWidgets(
    'Counting and Math Ops use unified math template without Supabase Picture Guess image',
    (tester) async {
      final mathQuestion = GameQuestion(
        prompt: 'Tính nhanh phép toán sau:',
        visualAsset: '12 + 8 = ?',
        choices: const ['18', '20', '22', '24'],
        correctAnswer: '20',
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: MultipleChoiceGameScreen(
              gameName: 'math_ops',
              gameTitle: 'Tính Nhanh',
              questions: [mathQuestion],
              timeLimitInSeconds: 10,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('TOÁN'), findsOneWidget);
      expect(find.text('TÍNH NHANH'), findsOneWidget);
      expect(find.text('CHỌN ĐÁP ÁN ĐÚNG'), findsOneWidget);
      expect(find.byKey(const Key('math-template-visual')), findsOneWidget);
      expect(find.byKey(const Key('picture-guess-image')), findsNothing);
      expect(find.text('12 + 8 = ?'), findsOneWidget);
    },
  );

  testWidgets(
    'Flashcard Speed Run uses unified template with topic image and Hint topic lookup',
    (tester) async {
      final flashcardQuestion = GameQuestion(
        prompt: 'What does "Apple" mean?',
        visualAsset: '🍎',
        choices: const ['Quả táo', 'Quả chuối', 'Con mèo', 'Con chó'],
        correctAnswer: 'Quả táo',
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: MultipleChoiceGameScreen(
              gameName: 'flashcard_speed',
              gameTitle: 'Flashcard Speed Run',
              questions: [flashcardQuestion],
              timeLimitInSeconds: 6,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('EN'), findsOneWidget);
      expect(find.text('FLASHCARD'), findsOneWidget);
      expect(find.text('CHOOSE THE CORRECT MEANING'), findsOneWidget);
      expect(find.byKey(const Key('picture-guess-image')), findsOneWidget);
      await tester.tap(find.byKey(const Key('picture-guess-hint-button')));
      await tester.pump();
      expect(find.text('TOPIC: FRUITS'), findsOneWidget);
    },
  );
}
