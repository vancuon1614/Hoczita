import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:hoczita_app/features/learn/views/learning_dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/services/learning_progress_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = LearningProgressService.instance;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
  });
  test('daily goal persists and changes the progress denominator', () async {
    expect(await service.getDailyMathTarget(), 20);
    await service.setDailyMathTarget(10);
    await service.recordMathCorrect(subject: 'math_counting');
    final progress = await service.getMathTodayProgress();
    expect(progress['target'], 10);
    expect(progress['percent'], 10);
    expect(
      (await SharedPreferences.getInstance()).getInt(
        'lp_daily_math_target_demo',
      ),
      10,
    );
    await expectLater(service.setDailyMathTarget(11), throwsArgumentError);
  });
  test(
    'weak topics need 3 attempts and strictly less than 70 percent',
    () async {
      await Future.wait([
        for (var i = 0; i < 10; i++)
          service.recordTopicAttempt(
            subject: 'math_ops',
            topic: 'Cộng',
            isCorrect: i < 7,
          ),
        for (var i = 0; i < 3; i++)
          service.recordTopicAttempt(
            subject: 'math_ops',
            topic: 'Trừ',
            isCorrect: i == 0,
          ),
        for (var i = 0; i < 3; i++)
          service.recordTopicAttempt(
            subject: 'math_counting',
            topic: 'Đếm số',
            isCorrect: false,
          ),
        for (var i = 0; i < 2; i++)
          service.recordTopicAttempt(
            subject: 'math_ops',
            topic: 'Nhân',
            isCorrect: false,
          ),
      ]);
      final topics = await service.getWeakTopics();
      expect(topics.map((row) => row['topic']), ['Đếm số', 'Trừ']);
      expect(topics.first['attempts'], 3);
      expect((await service.getWeakTopics(limit: 1)).length, 1);
      expect(await service.getWeakTopics(limit: 0), isEmpty);
      expect((await service.getReviewTopics()).map((row) => row['topic']), [
        'Đếm số',
        'Trừ',
        'Cộng',
      ]);
      expect(await service.getReviewTopics(limit: 0), isEmpty);
    },
  );
  testWidgets('daily goal editor updates progress on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LearningGoalsCard(expandLessonsInitially: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('edit-daily-goals')));
    await tester.tap(find.byKey(const Key('edit-daily-goals')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-math-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 câu/ngày'));
    await tester.pumpAndSettle();
    expect(find.text('0/10 câu đúng'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mastered topics still offer consolidation review', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        await service.recordTopicAttempt(
          subject: 'math_ops',
          topic: 'Cộng',
          isCorrect: true,
        );
      }
    });
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LearningGoalsCard(expandLessonsInitially: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cộng'), findsOneWidget);
    expect(find.text('Ôn tập củng cố'), findsOneWidget);
    expect(
      find.text('Làm ít nhất 3 câu mỗi chủ đề để xem gợi ý ôn tập.'),
      findsNothing,
    );
  });

  testWidgets(
    'overall progress without topic history still offers review entry points',
    (tester) async {
      await tester.runAsync(
        () => service.recordMathCorrect(subject: 'math_counting'),
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LearningGoalsCard(expandLessonsInitially: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ôn đếm số'), findsOneWidget);
      expect(find.text('Ôn cộng và trừ'), findsOneWidget);
    },
  );

  testWidgets('recommendations refresh after new topic results', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LearningGoalsCard(expandLessonsInitially: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        await service.recordTopicAttempt(
          subject: 'math_ops',
          topic: 'Trừ',
          isCorrect: false,
        );
      }
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(find.text('Chủ đề cần cải thiện'), findsOneWidget);
    expect(find.text('Trừ'), findsOneWidget);
    expect(find.text('0/3 câu đúng'), findsOneWidget);
    expect(find.text('Ôn đếm số'), findsNothing);
  });

  testWidgets(
    'English daily goal and review entry are visible on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LearningGoalsCard(expandLessonsInitially: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('edit-daily-goals')));
      await tester.tap(find.byKey(const Key('edit-daily-goals')));
      await tester.pumpAndSettle();
      final englishGoal = find.byKey(const Key('edit-english-goal'));
      expect(englishGoal, findsOneWidget);
      await tester.ensureVisible(englishGoal);
      await tester.tap(englishGoal);
      await tester.pumpAndSettle();
      await tester.tap(find.text('5 từ/ngày'));
      await tester.pumpAndSettle();
      expect(find.text('0/5 từ đúng'), findsOneWidget);
      expect(find.text('Học từ vựng tiếng Anh'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'English quiz mistakes produce subject-specific review suggestions',
    (tester) async {
      await tester.runAsync(
        () => service.recordBasicVocabQuizResults({
          'Dog': false,
          'Cat': true,
          'Lion': false,
        }),
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LearningGoalsCard(expandLessonsInitially: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1/10 từ đúng'), findsOneWidget);
      expect(find.text('Chủ đề Tiếng Anh cần cải thiện'), findsOneWidget);
      expect(find.text('Động Vật'), findsOneWidget);
      expect(find.text('1/3 từ'), findsOneWidget);
      await tester.runAsync(() async {
        await service.recordBasicVocabQuizResults({
          'Dog': true,
          'Cat': true,
          'Lion': true,
        });
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      expect(find.text('Ôn tập Tiếng Anh củng cố'), findsOneWidget);
      expect(find.text('Chủ đề Tiếng Anh cần cải thiện'), findsNothing);
      expect(find.text('3/10 từ đúng'), findsOneWidget);
    },
  );
}
