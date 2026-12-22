import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/checkin_provider.dart';
import 'checkin_logic.dart';
import 'month_checkin_sheet.dart';

class WeekCheckinRow extends ConsumerStatefulWidget {
  final VoidCallback onPlayGame;

  const WeekCheckinRow({super.key, required this.onPlayGame});

  @override
  ConsumerState<WeekCheckinRow> createState() => _WeekCheckinRowState();
}

class _WeekCheckinRowState extends ConsumerState<WeekCheckinRow>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  Timer? _reminderTimer;
  late DateTime _today;
  late List<DateTime> _weekDays;

  @override
  void initState() {
    super.initState();
    _initData();
    _reminderTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      final previousDay = _today;
      setState(_initData);
      if (!CheckinLogic.isSameDay(previousDay, _today)) {
        ref.read(checkinProvider.notifier).refreshStatus();
      }
    });

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  void _initData() {
    _today = DateTime.now();
    _today = DateTime(_today.year, _today.month, _today.day);
    int currentWeekday = _today.weekday;
    DateTime startOfWeek = _today.subtract(Duration(days: currentWeekday - 1));

    _weekDays = [];
    for (int i = 0; i < 7; i++) {
      _weekDays.add(startOfWeek.add(Duration(days: i)));
    }
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _showMonthSheet(Set<DateTime> checkedDates, bool hasCheckedInToday) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => MonthCheckinSheet(
        checkedDates: checkedDates,
        today: _today,
        hasCheckedInToday: hasCheckedInToday,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkinState = ref.watch(checkinProvider);
    final hasCheckedIn = checkinState.hasCheckedInToday;
    final reminder = CheckinLogic.reminder(
      now: DateTime.now(),
      checkedDates: checkinState.checkedDates,
      completed: hasCheckedIn,
    );
    final streak = CheckinLogic.calculateStreak(
      checkinState.checkedDates,
      _today,
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () =>
                  _showMonthSheet(checkinState.checkedDates, hasCheckedIn),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Thử thách điểm danh',
                            style: GoogleFonts.baloo2(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          'Chuỗi $streak ngày',
                          style: GoogleFonts.baloo2(
                            fontSize: 14,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Tooltip(
                          message: 'Xem lịch điểm danh',
                          child: SizedBox(
                            height: 48,
                            child: Icon(
                              Icons.calendar_month_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      reminder.message,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                  _buildWeeklyTracker(checkinState.checkedDates),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (hasCheckedIn)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  disabledBackgroundColor: const Color(0xFF16A34A),
                  disabledForegroundColor: Colors.white,
                ),
                onPressed: null,
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text(
                  'Hoàn thành thử thách',
                  textAlign: TextAlign.center,
                ),
              )
            else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: const Color(0xFF0047AB),
                ),
                onPressed: widget.onPlayGame,
                icon: const Icon(Icons.sports_esports_rounded),
                label: const Text(
                  'Bắt đầu thử thách',
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyTracker(Set<DateTime> checkedDates) {
    List<Widget> children = [];
    final labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    for (int i = 0; i < 7; i++) {
      DayCellState state = CheckinLogic.resolveState(
        _weekDays[i],
        _today,
        checkedDates,
      );
      children.add(Expanded(child: _buildDayCell(labels[i], state)));
    }
    return Row(children: children);
  }

  Widget _buildDayCell(String label, DayCellState state) {
    bool shouldPulse = CheckinLogic.shouldPulse(state);

    Widget innerCell;
    switch (state) {
      case DayCellState.checkedIn:
        innerCell = _buildCircle(
          const Color(0xFF047857),
          Icons.check_rounded,
          Colors.white,
        );
        break;
      case DayCellState.todayDone:
        innerCell = _buildCircle(
          const Color(0xFF047857),
          Icons.check_rounded,
          Colors.white,
        );
        break;
      case DayCellState.missed:
        innerCell = _buildCircle(
          const Color(0xFFE0E3E6),
          Icons.close_rounded,
          const Color(0xFF526077),
        );
        break;
      case DayCellState.todayPending:
        innerCell = _buildCircle(
          Colors.white,
          Icons.star_rounded,
          const Color(0xFFF59E0B),
          border: const Color(0xFFF59E0B),
        );
        break;
      case DayCellState.future:
        innerCell = _buildCircle(
          const Color(0xFFF2F4F7),
          Icons.lock_outline_rounded,
          const Color(0xFFBEC7D4),
        );
        break;
    }

    if (shouldPulse) {
      innerCell = ScaleTransition(
        scale: _pulseAnimation,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: innerCell,
        ),
      );
    }

    // Label styling

    Color labelColor = const Color(0xFF3F4852);
    if (state == DayCellState.todayPending) {
      labelColor = const Color(0xFFF59E0B);
    } else if (state == DayCellState.todayDone) {
      labelColor = const Color(0xFF047857);
    } else if (state == DayCellState.future) {
      labelColor = const Color(0xFF526077);
    }

    return Column(
      children: [
        SizedBox(height: 36, child: Center(child: innerCell)),
        const SizedBox(height: 5),
        Text(
          label,
          semanticsLabel:
              state == DayCellState.todayPending ||
                  state == DayCellState.todayDone
              ? '$label, hôm nay'
              : label,
          style: GoogleFonts.baloo2(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: labelColor,
          ),
        ),
      ],
    );
  }

  Widget _buildCircle(
    Color bgColor,
    IconData icon,
    Color iconColor, {
    Color? border,
  }) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: border != null ? Border.all(color: border, width: 2.2) : null,
      ),
      child: Icon(icon, color: iconColor, size: 20),
    );
  }
}
