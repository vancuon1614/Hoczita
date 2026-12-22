import 'dart:io';
import 'package:hoczita_app/core/widgets/global_chat_overlay.dart';
import 'package:hoczita_app/features/auth/providers/auth_provider.dart';
import 'package:hoczita_app/features/learn/views/widgets/week_checkin_row.dart';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/theme/app_theme.dart';
import 'package:hoczita_app/features/learn/services/learning_progress_service.dart';
import 'package:hoczita_app/features/learn/views/learning_dashboard_screen.dart';
import 'package:hoczita_app/features/learn/views/scanned_documents_screen.dart';
import 'package:hoczita_app/features/learn/views/learn_tab.dart';
import 'package:hoczita_app/features/learn/services/study_schedule_service.dart';
import 'package:hoczita_app/features/learn/models/study_schedule.dart';
import 'package:hoczita_app/features/learn/views/widgets/study_schedule_sheet.dart';
import 'package:hoczita_app/features/learn/views/topic_selection_sheet.dart';

class _TestAuth extends AuthNotifier {
  _TestAuth(this.signedIn);
  final bool signedIn;

  @override
  AuthState build() => AuthState(
    status: signedIn ? AuthStatus.authenticated : AuthStatus.unauthenticated,
    username: signedIn ? 'Nguyễn Minh Anh' : null,
    email: signedIn ? 'test@example.org' : null,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    final fontPath = Platform.environment['LEARNING_PATH_FONT'];
    if (fontPath != null) {
      final bytes = await File(fontPath).readAsBytes();
      for (final family in [
        'Baloo2_regular',
        'Baloo2_bold',
        'Baloo2_extraBold',
        'Baloo2_semiBold',
      ]) {
        await (FontLoader(
          family,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('unified journey fits $size at text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              useMaterial3: true,
              fontFamily: Platform.environment['LEARNING_PATH_FONT'] != null
                  ? 'Baloo2_regular'
                  : null,
              scaffoldBackgroundColor: AppColors.background,
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.primary,
                primary: AppColors.primary,
              ),
            ),
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: RepaintBoundary(
                  key: captureKey,
                  child: const Material(
                    color: AppColors.background,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(20),
                      child: LearningDashboardScreen(embedded: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Scaffold), findsOneWidget);
        expect(find.text('2 môn học'), findsNothing);
        final plan = find.byKey(const Key('study-plan-card'));
        expect(plan, findsOneWidget);
        final heading = find.descendant(
          of: find.byKey(const Key('journey-today')),
          matching: find.text('Mục tiêu hôm nay'),
        );
        expect(find.descendant(of: plan, matching: heading), findsNothing);
        expect(
          tester.getBottomLeft(heading).dy,
          lessThan(tester.getTopLeft(plan).dy),
        );
        final decoration =
            tester.widget<Container>(plan).decoration! as BoxDecoration;
        expect(decoration.border!.top.color, AppColors.surface);
        expect(decoration.border!.top.width, 2);
        for (final key in ['study-plan-schedule', 'journey-continue']) {
          expect(
            find.descendant(of: plan, matching: find.byKey(Key(key))),
            findsNothing,
          );
          expect(
            tester.getBottomLeft(find.byKey(Key(key))).dy,
            lessThan(tester.getTopLeft(plan).dy),
          );
        }
        expect(
          find.descendant(
            of: plan,
            matching: find.byIcon(Icons.calendar_month_outlined),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: plan,
            matching: find.byType(LinearProgressIndicator),
          ),
          findsNothing,
        );
        expect(find.byKey(const Key('journey-continue')), findsOneWidget);
        expect(
          tester.getRect(find.byKey(const Key('journey-continue'))).bottom,
          lessThanOrEqualTo(size.height),
        );
        expect(find.text('Làm quen với số'), findsNothing);
        expect(find.text('Nhìn hình, đoán tên'), findsNothing);
        expect(find.text('Tài liệu đã quét'), findsNothing);

        if (Platform.environment['CAPTURE_LEARNING_PATH'] == '1' &&
            scale == 1) {
          await tester.runAsync(() async {
            final boundary =
                captureKey.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await Directory('build/learning-path').create(recursive: true);
            await File(
              'build/learning-path/${size.width.toInt()}.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        await tester.tap(find.byKey(const Key('journey-continue')));
        await tester.pumpAndSettle();
        final lastChoice = find.byKey(const Key('choose-english-advanced'));
        await tester.ensureVisible(lastChoice);
        expect(lastChoice, findsOneWidget);
        Navigator.of(tester.element(lastChoice)).pop();
        await tester.pumpAndSettle();

        for (final subject in ['subject-math', 'subject-english']) {
          final header = find
              .descendant(
                of: find.byKey(Key(subject)),
                matching: find.byType(InkWell),
              )
              .first;
          await tester.ensureVisible(header);
          await tester.tap(header);
          await tester.pumpAndSettle();
        }
        expect(find.text('Làm quen với số'), findsOneWidget);
        expect(find.text('Nhìn hình, đoán tên'), findsOneWidget);

        expect(find.text('THỐNG KÊ HOẠT ĐỘNG'), findsNothing);
        expect(find.text('Xem thống kê học tập'), findsNothing);
        expect(find.text('Tài liệu đã quét'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets('one plan card opens the schedule and refreshes saved time', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LearningGoalsCard(expandLessonsInitially: false),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lịch học: Chưa bật nhắc học'), findsOneWidget);
    await tester.tap(find.byKey(const Key('study-plan-schedule')));
    await tester.pumpAndSettle();
    expect(find.byType(StudyScheduleSheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(StudyScheduleSheet))).pop();
    await tester.pumpAndSettle();
    // Simulate the persisted schedule + change event, without waiting on the
    // notification queue shared across separate fake-clock widget tests.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'study_schedule_demo',
      jsonEncode(
        StudySchedule(
          enabled: true,
          weekdays: [DateTime.now().weekday],
          hour: 23,
          minute: 59,
          subject: 'Tiếng Anh',
        ).toJson(),
      ),
    );
    StudyScheduleService.instance.version.value++;
    await tester.pumpAndSettle();
    expect(find.text('Lịch học: Tiếng Anh lúc 23:59'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('statistics open separately at 360dp with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: const LearningDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('THỐNG KÊ HOẠT ĐỘNG'), findsOneWidget);
    expect(find.text('Kế hoạch & Tiến độ học tập'), findsNothing);
    expect(find.byKey(const Key('journey-continue')), findsNothing);
    expect(find.text('Tài liệu đã quét'), findsOneWidget);
    await tester.ensureVisible(find.text('Tài liệu đã quét và lượt chơi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'neutral start lets users choose either subject after Math goal is reached',
    (tester) async {
      await tester.runAsync(() async {
        await LearningProgressService.instance.setDailyMathTarget(10);
        for (var i = 0; i < 10; i++) {
          await LearningProgressService.instance.recordMathCorrect(
            subject: 'math_counting',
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
      expect(find.text('Bắt đầu học hôm nay'), findsOneWidget);
      expect(find.text('10/10 câu đúng'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journey-continue')));
      await tester.pumpAndSettle();
      expect(find.text('Chọn bài học hôm nay'), findsOneWidget);
      for (final key in [
        'choose-counting',
        'choose-math-ops',
        'choose-english-basic',
        'choose-english-advanced',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget);
      }
      Navigator.of(tester.element(find.text('Chọn bài học hôm nay'))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(LearningGoalsCard), findsOneWidget);
      await tester.tap(find.byKey(const Key('journey-continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('choose-english-basic')));
      await tester.pumpAndSettle();
      expect(find.byType(TopicSelectionSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    for (final scale in [1.0, 1.3]) {
      for (final signedIn in [false, true]) {
        testWidgets('LearnTab $size scale $scale signedIn $signedIn', (
          tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          if (signedIn) {
            SharedPreferences.setMockInitialValues({
              'hoczita_scanned_documents_cache_demo': jsonEncode([
                {'id': 'doc', 'title': 'Động vật', 'subject': 'Tiếng Anh'},
              ]),
              'hoczita_custom_flashcards_cache_demo': jsonEncode([
                {
                  'id': 'card',
                  'document_id': 'doc',
                  'word': 'cat',
                  'meaning': 'mèo',
                  'created_at': '2026-01-01',
                },
              ]),
            });
          }
          await tester.pumpWidget(
            ProviderScope(
              overrides: [authProvider.overrideWith(() => _TestAuth(signedIn))],
              child: MaterialApp(
                theme: ThemeData(
                  fontFamily: Platform.environment['LEARNING_PATH_FONT'] != null
                      ? 'Baloo2_regular'
                      : null,
                ),
                home: MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    padding: const EdgeInsets.only(top: 24),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: const GlobalChatOverlay(
                    child: Scaffold(
                      body: LearnTab(),
                      bottomNavigationBar: SizedBox(height: 90),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));
          final start = find.byKey(const Key('journey-continue'));
          final library = find.text('Kho tài liệu');
          final review = find.byKey(const Key('journey-due-review'));
          expect(library, findsOneWidget);
          expect(
            find.byType(WeekCheckinRow),
            signedIn ? findsOneWidget : findsNothing,
          );
          expect(start.hitTestable(), findsOneWidget);
          expect(tester.getRect(start).bottom, lessThan(size.height - 180));
          expect(
            tester.getRect(start).bottom,
            lessThan(tester.getRect(library).top),
          );
          for (final control in [
            start,
            find.byKey(const Key('study-plan-schedule')),
          ]) {
            expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
          }
          expect(tester.takeException(), isNull);
          if (signedIn) {
            expect(find.text('1 thẻ cần ôn hôm nay'), findsOneWidget);
            expect(
              tester.getRect(review).bottom,
              lessThan(tester.getRect(library).top),
            );
            await tester.ensureVisible(review);
            await tester.tap(review);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            expect(find.text('Động vật'), findsOneWidget);
          } else {
            expect(review, findsNothing);
            await tester.ensureVisible(library);
            await tester.tap(library);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            expect(find.byType(ScannedDocumentsScreen), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
