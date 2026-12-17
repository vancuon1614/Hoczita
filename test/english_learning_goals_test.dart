import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/services/learning_progress_service.dart';
import 'package:hoczita_app/features/learn/services/study_schedule_service.dart';
import 'package:hoczita_app/features/learn/models/study_schedule.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = LearningProgressService.instance;
  final today = DateTime(2026, 12, 13, 18);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
  });

  test('English goal persists independently from Math goal', () async {
    expect(await service.getDailyEnglishTarget(), 10);
    await service.setDailyEnglishTarget(5);
    expect(await service.getDailyEnglishTarget(), 5);
    expect(await service.getDailyMathTarget(), 20);
    await expectLater(service.setDailyEnglishTarget(6), throwsArgumentError);
  });

  test(
    'daily progress counts unique correct words and updates wrong answers',
    () async {
      await service.recordBasicVocabQuizResults({
        'Dog': true,
        'Cat': false,
      }, now: today);
      await service.recordBasicVocabQuizResults({'DOG': true}, now: today);
      expect((await service.getEnglishTodayProgress(now: today))['count'], 1);
      await service.recordBasicVocabQuizResults({
        'Dog': false,
        'Cat': true,
      }, now: today);
      expect((await service.getEnglishTodayProgress(now: today))['count'], 1);
      expect((await service.getEnglishTodayProgress(now: today))['ratio'], 0.1);
    },
  );

  test(
    'a new day resets daily progress but retains mastery and goal',
    () async {
      await service.setDailyEnglishTarget(5);
      await service.recordBasicVocabQuizResults({'Dog': true}, now: today);
      final tomorrow = today.add(const Duration(days: 1));
      expect(
        (await service.getEnglishTodayProgress(now: tomorrow))['count'],
        0,
      );
      await service.recordBasicVocabQuizResults({'Cat': true}, now: tomorrow);
      final progress = await service.getEnglishTodayProgress(now: tomorrow);
      expect(progress['count'], 1);
      expect(progress['target'], 5);
      expect(await service.getBasicVocabQuizResults(), {
        'dog': true,
        'cat': true,
      });
    },
  );

  test('topic recommendations use latest distinct word results', () async {
    await service.recordBasicVocabQuizResults({
      'Dog': false,
      'Cat': true,
    }, now: today);
    expect(await service.getEnglishReviewTopics(), isEmpty);
    await service.recordBasicVocabQuizResults({'Lion': false}, now: today);
    final topic = (await service.getEnglishReviewTopics()).single;
    expect(topic['topic'], 'animal');
    expect(topic['attempts'], 3);
    expect(topic['correct'], 1);
    await service.recordBasicVocabQuizResults({'Dog': true}, now: today);
    expect((await service.getEnglishReviewTopics()).single['attempts'], 3);
    expect((await service.getEnglishReviewTopics()).single['correct'], 2);
  });

  test('historical mastery is not assigned to today without a date', () async {
    SharedPreferences.setMockInitialValues({
      'lp_english_quiz_results_demo': '{"dog":true,"cat":true,"lion":true}',
    });
    expect((await service.getEnglishTodayProgress(now: today))['count'], 0);
    expect((await service.getEnglishReviewTopics()).single['correct'], 3);
  });

  test('reminder completion follows the selected subject', () async {
    StudySchedule schedule(String subject) => StudySchedule(
      enabled: true,
      weekdays: [1],
      hour: 18,
      minute: 0,
      subject: subject,
    );
    await service.setDailyEnglishTarget(5);
    await service.recordBasicVocabQuizResults({
      'Dog': true,
      'Cat': true,
      'Lion': true,
      'Tiger': true,
      'Bear': true,
    });
    final reminders = StudyScheduleService.instance;
    expect(await reminders.isGoalCompleted(schedule('Tiếng Anh')), isTrue);
    expect(await reminders.isGoalCompleted(schedule('Toán')), isFalse);
    expect(await reminders.isGoalCompleted(schedule('Cả hai')), isFalse);
  });
}
