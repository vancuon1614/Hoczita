import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../core/services/supabase_service.dart';
import '../models/study_schedule.dart';
import 'learning_progress_service.dart';

class StudyScheduleService {
  StudyScheduleService._();
  static final instance = StudyScheduleService._();
  final ValueNotifier<int> version = ValueNotifier(0);
  final _notifications = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Future<void> _notificationWrites = Future.value();

  String _key() {
    final service = SupabaseService.instance;
    if (service.isOfflineDemoMode) return 'study_schedule_demo';
    if (service.isConfigured) {
      final userId = service.client.auth.currentUser?.id;
      if (userId != null) return 'study_schedule_$userId';
    }
    return 'study_schedule_guest';
  }

  StudySchedule _decode(String? raw) {
    try {
      return StudySchedule.fromJson(
        jsonDecode(raw ?? '{}') as Map<String, dynamic>,
      );
    } catch (_) {
      return StudySchedule(
        enabled: false,
        weekdays: [1, 2, 3, 4, 5],
        hour: 18,
        minute: 0,
        subject: 'Cả hai',
      );
    }
  }

  Future<StudySchedule> load() async {
    final key = _key();
    return _decode((await SharedPreferences.getInstance()).getString(key));
  }

  Future<void> save(StudySchedule schedule) async {
    final key = _key();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(schedule.toJson()));
    await prefs.remove('${key}_dismissed');
    version.value++;
    await syncNotifications(requestPermission: schedule.enabled);
  }

  static String _day(DateTime now) => '${now.year}-${now.month}-${now.day}';

  Future<bool> isGoalCompleted(StudySchedule schedule) async {
    final progress = LearningProgressService.instance;
    if (schedule.subject == 'Tiếng Anh') {
      return (await progress.getEnglishTodayProgress())['ratio'] == 1.0;
    }
    final math = await progress.getMathTodayProgress();
    if (schedule.subject == 'Toán') {
      return math['ratio'] == 1.0;
    }
    final english = await progress.getEnglishTodayProgress();
    return math['ratio'] == 1.0 && english['ratio'] == 1.0;
  }

  Future<void> dismissToday({DateTime? now}) async {
    final key = _key();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${key}_dismissed', _day(now ?? DateTime.now()));
    version.value++;
    await syncNotifications();
  }

  Future<bool> shouldRemind({
    required bool goalCompleted,
    DateTime? now,
  }) async {
    final key = _key();
    final date = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('${key}_dismissed') != _day(date) &&
        _decode(prefs.getString(key)).isDue(date, goalCompleted: goalCompleted);
  }

  /// UTC instants are calculated from device-local dates.
  /// shortcut: weekly reminders retain the current UTC offset until app resume;
  /// use a device IANA timezone provider if supporting travel or DST while closed.
  Future<void> syncNotifications({bool requestPermission = false}) {
    final key = _key();
    final operation = _notificationWrites.then((_) async {
      if (kIsWeb ||
          defaultTargetPlatform != TargetPlatform.android ||
          Platform.environment.containsKey('FLUTTER_TEST')) {
        return;
      }
      try {
        if (!_initialized) {
          _initialized =
              await _notifications.initialize(
                const InitializationSettings(
                  android: AndroidInitializationSettings('@mipmap/ic_launcher'),
                ),
              ) ??
              false;
        }
        if (!_initialized) return;
        for (var day = 1; day <= 7; day++) {
          await _notifications.cancel(4500 + day);
        }
        if (key != _key() || key.endsWith('_guest')) return;
        final prefs = await SharedPreferences.getInstance();
        final schedule = _decode(prefs.getString(key));
        if (!schedule.enabled) return;
        final android = _notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (requestPermission) await android?.requestNotificationsPermission();
        if (await android?.areNotificationsEnabled() == false) return;
        final completed = await isGoalCompleted(schedule);
        if (key != _key()) return;
        final now = DateTime.now();
        final skipToday =
            prefs.getString('${key}_dismissed') == _day(now) || completed;
        for (final day in schedule.weekdays) {
          var date = DateTime(
            now.year,
            now.month,
            now.day + (day - now.weekday + 7) % 7,
            schedule.hour,
            schedule.minute,
          );
          if (!date.isAfter(now) || (day == now.weekday && skipToday)) {
            date = DateTime(
              date.year,
              date.month,
              date.day + 7,
              date.hour,
              date.minute,
            );
          }
          await _notifications.zonedSchedule(
            4500 + day,
            'Đến giờ học',
            'Cùng ôn ${schedule.subject} và hoàn thành mục tiêu hôm nay.',
            tz.TZDateTime.from(date, tz.UTC),
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'study_schedule',
                'Lịch học',
                channelDescription: 'Nhắc lịch học cá nhân',
                importance: Importance.defaultImportance,
                priority: Priority.defaultPriority,
              ),
            ),
            // Inexact scheduling also works without exact-alarm permission.
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      } on MissingPluginException {
        // Unit/widget tests and platforms without the native Android plugin.
      } on PlatformException catch (error) {
        debugPrint('Study notification unavailable: ${error.code}');
      }
    });
    _notificationWrites = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }
}
