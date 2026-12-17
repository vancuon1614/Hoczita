import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hoczita_app/features/learn/services/learning_progress_service.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/learn/models/study_schedule.dart';
import 'package:hoczita_app/features/learn/services/study_schedule_service.dart';
import 'package:hoczita_app/features/learn/views/widgets/study_schedule_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = StudyScheduleService.instance;
  final sunday = DateTime(2026, 12, 13, 18);
  group('user isolation', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Supabase.initialize(
        url: 'https://example.supabase.co',
        publishableKey: 'test-key',
        httpClient: MockClient((_) async => http.Response('{}', 400)),
        authOptions: const FlutterAuthClientOptions(
          autoRefreshToken: false,
          detectSessionInUri: false,
        ),
      );
    });
    tearDown(() async => Supabase.instance.dispose());
    test(
      'schedules goals topics and SRS do not leak across accounts',
      () async {
        Future<void> login(String id) =>
            Supabase.instance.client.auth.setInitialSession(
              jsonEncode({
                'access_token': 'test-token',
                'refresh_token': 'test-refresh',
                'token_type': 'bearer',
                'expires_in': 3600,
                'user': {
                  'id': id,
                  'aud': 'authenticated',
                  'email': '$id@example.com',
                  'app_metadata': {},
                  'user_metadata': {},
                  'created_at': '2026-01-01T00:00:00Z',
                },
              }),
            );
        final progress = LearningProgressService.instance;
        final cards = CustomFlashcardService.instance;
        await login('student-a');
        await service.save(
          StudySchedule(
            enabled: true,
            weekdays: [7],
            hour: 18,
            minute: 0,
            subject: 'Toán',
          ),
        );
        await progress.setDailyMathTarget(10);
        await progress.setDailyEnglishTarget(5);
        await progress.recordBasicVocabQuizResults({'Dog': true});
        for (var i = 0; i < 3; i++) {
          await progress.recordTopicAttempt(
            subject: 'math_ops',
            topic: 'Trừ',
            isCorrect: false,
          );
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'hoczita_custom_flashcards_cache_student-a',
          jsonEncode([
            {
              'id': 'same-card',
              'user_id': 'student-a',
              'document_id': 'doc',
              'word': 'Apple',
              'meaning': 'Táo',
              'created_at': '2026-01-01',
            },
          ]),
        );
        await cards.recordReviewResult('same-card', remembered: true);
        await login('student-b');
        expect((await service.load()).enabled, isFalse);
        expect(await progress.getDailyMathTarget(), 20);
        expect(await progress.getDailyEnglishTarget(), 10);
        expect((await progress.getEnglishTodayProgress())['count'], 0);
        expect(await progress.getWeakTopics(), isEmpty);
        expect(await cards.getAllFlashcards(), isEmpty);
        await login('student-a');
        expect((await service.load()).enabled, isTrue);
        expect(await progress.getDailyMathTarget(), 10);
        expect(await progress.getDailyEnglishTarget(), 5);
        expect((await progress.getEnglishTodayProgress())['count'], 1);
        expect((await progress.getWeakTopics()).single['topic'], 'Trừ');
        expect((await cards.getAllFlashcards()).single.reviewCount, 1);
      },
    );
  });
  group('offline schedules', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SupabaseService.instance.enableOfflineDemoMode();
    });
    test(
      'reminder respects enabled days, time, completion and daily dismissal',
      () async {
        final schedule = StudySchedule(
          enabled: true,
          weekdays: [7],
          hour: 18,
          minute: 0,
          subject: 'Toán',
        );
        expect(schedule.isDue(sunday, goalCompleted: false), isTrue);
        expect(
          schedule.isDue(
            sunday.subtract(const Duration(minutes: 1)),
            goalCompleted: false,
          ),
          isFalse,
        );
        expect(
          schedule.isDue(
            sunday.add(const Duration(days: 1)),
            goalCompleted: false,
          ),
          isFalse,
        );
        expect(schedule.isDue(sunday, goalCompleted: true), isFalse);
        await service.save(schedule);
        expect((await service.load()).toJson(), schedule.toJson());
        await service.dismissToday(now: sunday);
        expect(
          await service.shouldRemind(now: sunday, goalCompleted: false),
          isFalse,
        );
        expect(
          await service.shouldRemind(
            now: sunday.add(const Duration(days: 7)),
            goalCompleted: false,
          ),
          isTrue,
        );
        await service.save(
          StudySchedule(
            enabled: false,
            weekdays: [7],
            hour: 18,
            minute: 0,
            subject: 'Toán',
          ),
        );
        expect(
          await service.shouldRemind(now: sunday, goalCompleted: false),
          isFalse,
        );
      },
    );
    test(
      'invalid enabled schedules are rejected and native plugin absence is safe',
      () async {
        expect(
          () => StudySchedule(
            enabled: true,
            weekdays: [],
            hour: 18,
            minute: 0,
            subject: 'Toán',
          ),
          throwsArgumentError,
        );
        expect(
          () => StudySchedule(
            enabled: true,
            weekdays: [8],
            hour: 18,
            minute: 0,
            subject: 'Toán',
          ),
          throwsArgumentError,
        );
        expect(
          () => StudySchedule(
            enabled: true,
            weekdays: [1],
            hour: 25,
            minute: 0,
            subject: 'Toán',
          ),
          throwsArgumentError,
        );
        await service.syncNotifications();
      },
    );
    testWidgets('schedule sheet saves on a 360dp screen', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => StudyScheduleSheet.show(context),
                child: const Text('Mở lịch'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Mở lịch'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Lưu lịch học'));
      await tester.tap(find.text('Lưu lịch học'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect((await service.load()).enabled, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
