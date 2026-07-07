import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/utils.dart';
import '../../models/assignment.dart';
import '../../models/lecture.dart';
import '../../providers/assignment_providers.dart';
import '../../providers/lecture_providers.dart';
import '../../providers/session_providers.dart';
import '../../services/session_manager.dart';
import '../../widgets/calendar_event_labels.dart';
import '../../widgets/lecture_tile.dart';
import '../auth/webview_login_screen.dart';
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

  String _labelOf(Object? event) {
    if (event is Lecture) return event.name;
    if (event is Assignment) return event.title;
    if (event is GoogleCalendarEvent) return event.title;
    return '';
  }

  Color _colorOf(Object? event, ColorScheme scheme) {
    if (event is Lecture) return event.color;
    if (event is Assignment) return event.status.color;
    if (event is GoogleCalendarEvent) return Colors.green.shade700;
    return scheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final conn = ref.watch(connectionStateProvider);
    final format = ref.watch(lectureCalendarFormatProvider);
    final showAssignments =
        ref.watch(showAssignmentsOnLectureCalendarProvider);
    final lecturesAsync = ref.watch(lecturesProvider);
    final googleAsync = ref.watch(googleEventsProvider);
    final lectures = lecturesAsync.valueOrNull ?? const <Lecture>[];
    final assignments =
        ref.watch(assignmentsProvider).valueOrNull ?? const <Assignment>[];
    final googleEvents =
        googleAsync.valueOrNull ?? const <GoogleCalendarEvent>[];
    final googleLinked = conn.google;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();

    if (!conn.koan) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.login, size: 56, color: scheme.onSurfaceVariant),
              const SizedBox(height: 16),
              Text(
                'KOANに未ログインです。\nログインすると授業日程を自動取得します。',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () =>
                    openWebViewLogin(context, ScrapeTarget.koan),
                icon: const Icon(Icons.login),
                label: const Text('KOANにログイン'),
              ),
            ],
          ),
        ),
      );
    }

    List<Object> eventsFor(DateTime day) => <Object>[
          ...lectures.where((l) => isSameDay(l.start, day)),
          if (googleLinked)
            ...googleEvents.where((g) => isSameDay(g.start, day)),
          if (showAssignments)
            ...assignments.where((a) => isSameDay(a.dueDate, day)),
        ];

    final dayLectures = lectures
        .where((l) => isSameDay(l.start, _selectedDay))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final dayGoogle = googleLinked
        ? (googleEvents
            .where((g) => isSameDay(g.start, _selectedDay))
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start)))
        : const <GoogleCalendarEvent>[];
    final dayAssignments = showAssignments
        ? (assignments
            .where((a) => isSameDay(a.dueDate, _selectedDay))
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate)))
        : const <Assignment>[];
    final isEmpty =
        dayLectures.isEmpty && dayGoogle.isEmpty && dayAssignments.isEmpty;

    return Column(
      children: [
        if (lecturesAsync.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: LinearProgressIndicator(),
          ),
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
                      .read(
                          showAssignmentsOnLectureCalendarProvider.notifier)
                      .state = v,
                ),
                const SizedBox(width: 8),
                if (googleLinked)
                  Chip(
                    avatar: googleAsync.isLoading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child:
                                CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.event, size: 16),
                    label: const Text('Google予定 表示中'),
                  ),
              ],
            ),
          ),
        ),
        if (googleLinked && googleAsync.hasError)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'Googleカレンダー取得エラー: ${googleAsync.error}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style:
                  theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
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
          rowHeight: format == CalendarFormat.month ? 62 : 74,
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
          ),
          selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
          eventLoader: eventsFor,
          onDaySelected: (selected, focused) => setState(() {
            _selectedDay = selected;
            _focusedDay = focused;
          }),
          onPageChanged: (focused) => _focusedDay = focused,
          onFormatChanged: (f) =>
              ref.read(lectureCalendarFormatProvider.notifier).state = f,
          calendarStyle: CalendarStyle(
            cellAlignment: Alignment.topCenter,
            todayDecoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
          ),
          calendarBuilders: CalendarBuilders(
            markerBuilder: (context, day, events) => buildCalendarEventLabels(
              context: context,
              events: events,
              labelOf: _labelOf,
              colorOf: (e) => _colorOf(e, scheme),
              maxLabels: format == CalendarFormat.week ? 3 : 2,
            ),
          ),
        ),
        const Divider(height: 1),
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
                      backgroundColor: Colors.green.withValues(alpha: 0.15),
                      child: const Icon(Icons.event, color: Colors.green),
                    ),
                    title: Text(g.title),
                    subtitle: Text('${g.timeRangeLabel}・Googleカレンダー'),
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
