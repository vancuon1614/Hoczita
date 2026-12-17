import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../models/study_schedule.dart';
import '../../services/study_schedule_service.dart';
import '../../services/learning_progress_service.dart';
import '../counting_lesson_screen.dart';
import '../topic_selection_sheet.dart';

class StudyScheduleSheet extends StatefulWidget {
  const StudyScheduleSheet({super.key});
  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => const StudyScheduleSheet(),
  );
  @override
  State<StudyScheduleSheet> createState() => _StudyScheduleSheetState();
}

class _StudyScheduleSheetState extends State<StudyScheduleSheet> {
  bool _enabled = false;
  final Set<int> _days = {1, 2, 3, 4, 5};
  TimeOfDay _time = const TimeOfDay(hour: 18, minute: 0);
  String _subject = 'Cả hai';
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await StudyScheduleService.instance.load();
    if (!mounted) return;
    setState(() {
      _enabled = value.enabled;
      _days
        ..clear()
        ..addAll(value.weekdays);
      _time = TimeOfDay(hour: value.hour, minute: value.minute);
      _subject = value.subject;
      _loading = false;
    });
  }

  Future<void> _save() async {
    if (_saving || (_enabled && _days.isEmpty)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await StudyScheduleService.instance.save(
        StudySchedule(
          enabled: _enabled,
          weekdays: _days.toList(),
          hour: _time.hour,
          minute: _time.minute,
          subject: _subject,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Chưa thể lưu lịch. Hãy thử lại.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Lịch học cá nhân',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bật nhắc học'),
                  value: _enabled,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _enabled = value),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(day == 7 ? 'CN' : 'T${day + 1}'),
                        selected: _days.contains(day),
                        onSelected: _saving
                            ? null
                            : (selected) => setState(() {
                                if (selected) {
                                  _days.add(day);
                                } else {
                                  _days.remove(day);
                                }
                              }),
                      ),
                  ],
                ),
                if (_enabled && _days.isEmpty)
                  const Text('Chọn ít nhất một ngày học.'),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Giờ học'),
                  subtitle: Text(_time.format(context)),
                  trailing: const Icon(Icons.schedule),
                  onTap: _saving
                      ? null
                      : () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: _time,
                          );
                          if (time != null && mounted) {
                            setState(() => _time = time);
                          }
                        },
                ),
                DropdownButtonFormField<String>(
                  initialValue: _subject,
                  decoration: const InputDecoration(labelText: 'Môn ưu tiên'),
                  items: StudySchedule.subjects
                      .map(
                        (subject) => DropdownMenuItem(
                          value: subject,
                          child: Text(subject),
                        ),
                      )
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _subject = value!),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Thông báo theo giờ thiết bị, có thể đến trễ khi Android tiết kiệm pin. '
                  'Mở lại ứng dụng sau khi đổi múi giờ để cập nhật lịch.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (_error != null) Text(_error!),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saving || (_enabled && _days.isEmpty)
                      ? null
                      : _save,
                  child: Text(_saving ? 'Đang lưu...' : 'Lưu lịch học'),
                ),
              ],
            ),
    ),
  );
}

class StudyReminderBanner extends StatefulWidget {
  const StudyReminderBanner({super.key});
  @override
  State<StudyReminderBanner> createState() => _StudyReminderBannerState();
}

class _StudyReminderBannerState extends State<StudyReminderBanner>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _visible = false;
  bool _goalCompleted = false;
  StudySchedule? _schedule;
  int _request = 0;

  void _startStudy() {
    if (_schedule?.subject == 'Tiếng Anh') {
      TopicSelectionSheet.show(context);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CountingLessonScreen()),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    StudyScheduleService.instance.version.addListener(_refresh);
    LearningProgressService.instance.progressVersion.addListener(
      _progressChanged,
    );
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
    _refresh();
    StudyScheduleService.instance.syncNotifications();
  }

  void _progressChanged() {
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
      StudyScheduleService.instance.syncNotifications();
    }
  }

  Future<void> _refresh() async {
    final request = ++_request;
    final schedule = await StudyScheduleService.instance.load();
    final completed = await StudyScheduleService.instance.isGoalCompleted(
      schedule,
    );
    final visible = await StudyScheduleService.instance.shouldRemind(
      goalCompleted: completed,
    );
    if (!mounted || request != _request) return;
    if (_goalCompleted != completed) {
      StudyScheduleService.instance.syncNotifications();
    }
    setState(() {
      _visible = visible;
      _schedule = schedule;
      _goalCompleted = completed;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    StudyScheduleService.instance.version.removeListener(_refresh);
    LearningProgressService.instance.progressVersion.removeListener(
      _progressChanged,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !_visible
      ? const SizedBox.shrink()
      : Card(
          color: AppColors.primaryLight,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Đến giờ học ${_schedule!.subject} lúc ${_schedule!.timeLabel}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilledButton(
                      onPressed: _startStudy,
                      child: const Text('Bắt đầu học ngay'),
                    ),
                    TextButton(
                      onPressed: () =>
                          StudyScheduleService.instance.dismissToday(),
                      child: const Text('Tạm ẩn hôm nay'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
}
