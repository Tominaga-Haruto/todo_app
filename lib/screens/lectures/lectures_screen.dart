import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/utils.dart';
import '../../models/assignment.dart';
import '../../models/lecture.dart';
import '../../providers/assignment_providers.dart';
import '../../providers/lecture_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/lecture_tile.dart';
import '../assignments/assignment_detail_screen.dart';

/// 授業画面（右タブ）: 週/月カレンダー、課題表示トグル、Googleカレンダー統合
class LecturesScreen extends ConsumerStatefulWidget {
  const LecturesScreen({super.key});

  @override
  ConsumerState<LecturesScreen> createState() => _LecturesScreenState();
}

class _LecturesScreenState extends ConsumerState<LecturesScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  List<Object> _eventsFor(
    DateTime day, {
    required List<Lecture> lectures,
    required List<Assignment> assignments,
    required List<GoogleCalendarEvent> googleEvents,
    required bool showAssignments,
    required bool googleLinked,
  }) {
    return <Object>[
      ...lectures.where((l) => l.weekday == day.weekday),
      if (googleLinked)
        ...googleEvents.where((g) => g.weekday == day.weekday),
      if (showAssignments)
        ...assignments.where((a) => isSameDay(a.dueDate, day)),
    ];
  }

  void _showGoogleDialog(bool linked) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Googleカレンダー連携'),
        content: Text(
          linked
              ? 'Googleカレンダーとの連携を解除しますか？'
              : 'Googleアカウントのカレンダー予定を授業カレンダーに統合表示します。\n（モック実装のため、サンプル予定が表示されます）',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(linkSettingsProvider.notifier).toggleGoogleLink();
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    linked
                        ? 'Googleカレンダー連携を解除しました'
                        : 'Googleカレンダーと連携しました（モック）',
                  ),
                ),
              );
            },
            child: Text(linked ? '解除する' : '連携する'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final format = ref.watch(lectureCalendarFormatProvider);
    final showAssignments =
        ref.watch(showAssignmentsOnLectureCalendarProvider);
    final googleLinked = ref.watch(linkSettingsProvider).googleLinked;
    final lectures = ref.watch(lecturesProvider);
    final assignments = ref.watch(assignmentsProvider);
    final googleEvents = ref.watch(googleEventsProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();

    // 選択日の各予定
    final dayLectures = lectures
        .where((l) => l.weekday == _selectedDay.weekday)
        .toList()
      ..sort((a, b) => a.period.compareTo(b.period));
    final dayGoogle = googleLinked
        ? googleEvents
            .where((g) => g.weekday == _selectedDay.weekday)
            .toList()
        : <GoogleCalendarEvent>[];
    final dayAssignments = showAssignments
        ? (assignments
            .where((a) => isSameDay(a.dueDate, _selectedDay))
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate)))
        : <Assignment>[];
    final isEmpty =
        dayLectures.isEmpty && dayGoogle.isEmpty && dayAssignments.isEmpty;

    return Column(
      children: [
        // ------------------------------------------------ 週/月トグル
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SegmentedButton<CalendarFormat>(
            segments: const [
              ButtonSegment(
                value: CalendarFormat.week,
                label: Text('週'),
                icon: Icon(Icons.view_week_outlined),
              ),
              ButtonSegment(
                value: CalendarFormat.month,
                label: Text('月'),
                icon: Icon(Icons.calendar_month_outlined),
              ),
            ],
            selected: {format},
            onSelectionChanged: (s) => ref
                .read(lectureCalendarFormatProvider.notifier)
                .state = s.first,
          ),
        ),
        // -------------------------------------- 表示トグル / Google連携
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                FilterChip(
                  avatar: const Icon(Icons.assignment_outlined, size: 16),
                  label: const Text('課題も表示'),
                  selected: showAssignments,
                  onSelected: (v) => ref
                      .read(showAssignmentsOnLectureCalendarProvider
                          .notifier)
                      .state = v,
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: const Icon(Icons.event_outlined, size: 16),
                  label: Text(
                      googleLinked ? 'Google連携中' : 'Googleカレンダー連携'),
                  selected: googleLinked,
                  onSelected: (_) => _showGoogleDialog(googleLinked),
                ),
              ],
            ),
          ),
        ),
        // ------------------------------------------------ カレンダー
        TableCalendar<Object>(
          locale: 'ja_JP',
          firstDay: DateTime(now.year - 1, 1, 1),
          lastDay: DateTime(now.year + 1, 12, 31),
          focusedDay: _focusedDay,
          startingDayOfWeek: StartingDayOfWeek.monday,
          calendarFormat: format,
          availableCalendarFormats: const {
            CalendarFormat.month: '月',
            CalendarFormat.week: '週',
          },
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
          ),
          selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
          eventLoader: (day) => _eventsFor(
            day,
            lectures: lectures,
            assignments: assignments,
            googleEvents: googleEvents,
            showAssignments: showAssignments,
            googleLinked: googleLinked,
          ),
          onDaySelected: (selected, focused) => setState(() {
            _selectedDay = selected;
            _focusedDay = focused;
          }),
          onPageChanged: (focused) => _focusedDay = focused,
          onFormatChanged: (f) =>
              ref.read(lectureCalendarFormatProvider.notifier).state = f,
          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
            markerDecoration: BoxDecoration(
              color: scheme.tertiary,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const Divider(height: 1),
        // ------------------------------------------------ 選択日の予定
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  '${dateLabel(_selectedDay)} の予定',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              if (isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      '予定はありません',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ),
              for (final l in dayLectures) LectureTile(lecture: l),
              for (final g in dayGoogle)
                Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          Colors.green.withValues(alpha: 0.15),
                      child:
                          const Icon(Icons.event, color: Colors.green),
                    ),
                    title: Text(g.title),
                    subtitle: Text('${g.timeLabel}・Googleカレンダー'),
                  ),
                ),
              for (final a in dayAssignments)
                Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: Icon(Icons.assignment_outlined,
                        color: a.status.color),
                    title: Text(
                      a.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                        '${timeLabel(a.dueDate)} 締切・${a.courseName}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AssignmentDetailScreen(assignmentId: a.id),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
