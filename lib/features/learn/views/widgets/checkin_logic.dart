enum DayCellState { checkedIn, missed, todayPending, todayDone, future }

class CheckinLogic {
  static ({String title, String message}) reminder({
    required DateTime now,
    required Set<DateTime> checkedDates,
    required bool completed,
  }) {
    final today = normalize(now);
    if (completed) {
      return (
        title: 'Hoàn thành thành công',
        message:
            'Tuyệt vời! Bạn đã thắp sáng sao hôm nay và giữ vững chuỗi học tập.',
      );
    }
    if (now.hour >= 20) {
      return (
        title: 'Sắp hết ngày',
        message:
            'Ngày sắp kết thúc rồi! Hoàn thành thử thách để giữ chuỗi học tập nhé.',
      );
    }
    final past =
        checkedDates
            .map(normalize)
            .where((date) => date.isBefore(today))
            .toList()
          ..sort();
    if (past.isEmpty) {
      return (
        title: 'Bắt đầu chuỗi mới',
        message:
            'Một khởi đầu mới! Hoàn thành thử thách hôm nay để bắt đầu chuỗi học tập nhé.',
      );
    }
    final gap = today.difference(past.last).inDays;
    if (gap >= 3) {
      return (
        title: 'Quay lại sau nhiều ngày',
        message:
            'Đã lâu rồi chúng mình chưa gặp nhau. Cùng hoàn thành một thử thách nhỏ hôm nay nhé!',
      );
    }
    if (gap == 2) {
      return (
        title: 'Đã bỏ lỡ một ngày',
        message:
            'Chúng mình đã bỏ lỡ một ngày học. Cùng bắt đầu lại hôm nay nhé!',
      );
    }
    if (now.hour >= 12) {
      return (
        title: 'Sao hôm nay đang chờ bạn',
        message:
            'Sao hôm nay đang chờ bạn thắp sáng! Hoàn thành thử thách hôm nay nhé.',
      );
    }
    return (
      title: 'Nhắc hoàn thành thử thách hôm nay',
      message:
          'Cùng hoàn thành một thử thách nhỏ để thắp sáng sao hôm nay và giữ chuỗi học tập nhé!',
    );
  }

  static DateTime normalize(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static DayCellState resolveState(
    DateTime date,
    DateTime today,
    Set<DateTime> checkedDates, [
    bool? todayStatus,
  ]) {
    DateTime normDate = normalize(date);
    DateTime normToday = normalize(today);

    // Normalizing all checked dates for safety
    bool checked = checkedDates.any((d) => isSameDay(d, normDate));
    bool isToday = isSameDay(normDate, normToday);

    if (normDate.isAfter(normToday)) return DayCellState.future;
    if (isToday) {
      bool isDone = todayStatus ?? checked;
      return isDone ? DayCellState.todayDone : DayCellState.todayPending;
    }
    return checked ? DayCellState.checkedIn : DayCellState.missed;
  }

  static bool shouldPulse(DayCellState state) =>
      state == DayCellState.todayPending;

  // Helpers for calendar
  static List<DateTime> getDaysInWeek(DateTime anyDayInWeek) {
    DateTime norm = normalize(anyDayInWeek);
    // 1 = Monday, 7 = Sunday
    int weekday = norm.weekday;
    DateTime monday = norm.subtract(Duration(days: weekday - 1));
    return List.generate(7, (index) => monday.add(Duration(days: index)));
  }

  static int calculateStreak(Set<DateTime> checkedDates, DateTime today) {
    DateTime normToday = normalize(today);
    bool todayChecked = checkedDates.any((d) => isSameDay(d, normToday));

    int streak = todayChecked ? 1 : 0;
    DateTime checkDay = normToday.subtract(const Duration(days: 1));

    while (checkedDates.any((d) => isSameDay(d, checkDay))) {
      streak++;
      checkDay = checkDay.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static List<DateTime> getDaysInMonthGrid(DateTime month) {
    DateTime norm = normalize(DateTime(month.year, month.month, 1));
    int firstWeekday = norm.weekday; // 1 = Monday, 7 = Sunday

    // Calculate days to subtract to reach Monday
    DateTime firstDayOfGrid = norm.subtract(Duration(days: firstWeekday - 1));

    List<DateTime> days = [];
    // 42 days grid covers 6 weeks which fits any month
    for (int i = 0; i < 42; i++) {
      days.add(firstDayOfGrid.add(Duration(days: i)));
    }
    return days;
  }
}
