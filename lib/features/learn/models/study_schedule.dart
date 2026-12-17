class StudySchedule {
  final bool enabled;
  final List<int> weekdays;
  final int hour;
  final int minute;
  final String subject;
  static const subjects = ['Toán', 'Tiếng Anh', 'Cả hai'];

  StudySchedule({
    required this.enabled,
    required List<int> weekdays,
    required this.hour,
    required this.minute,
    required this.subject,
  }) : weekdays = List.unmodifiable(weekdays.toSet().toList()..sort()) {
    if (hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59 ||
        !subjects.contains(subject) ||
        weekdays.any((day) => day < 1 || day > 7) ||
        (enabled && weekdays.isEmpty)) {
      throw ArgumentError('Lịch học không hợp lệ');
    }
  }

  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  bool isDue(DateTime now, {required bool goalCompleted}) =>
      enabled &&
      weekdays.contains(now.weekday) &&
      !goalCompleted &&
      now.hour * 60 + now.minute >= hour * 60 + minute;

  factory StudySchedule.fromJson(Map<String, dynamic> json) => StudySchedule(
    enabled: json['enabled'] == true,
    weekdays: (json['weekdays'] as List? ?? [1, 2, 3, 4, 5]).cast<int>(),
    hour: json['hour'] as int? ?? 18,
    minute: json['minute'] as int? ?? 0,
    subject: json['subject'] as String? ?? 'Cả hai',
  );
  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'weekdays': weekdays,
    'hour': hour,
    'minute': minute,
    'subject': subject,
  };
}
