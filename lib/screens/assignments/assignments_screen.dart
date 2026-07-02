import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/utils.dart';
import '../../models/assignment.dart';
import '../../providers/assignment_providers.dart';
import '../../widgets/assignment_card.dart';
import 'attachments_screen.dart';

/// 課題画面（左タブ）: リスト / カレンダーのトグル切り替え
class AssignmentsScreen extends ConsumerWidget {
  const AssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(assignmentViewProvider);
    final dateFilter = ref.watch(assignmentDateFilterProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<AssignmentView>(
                  segments: const [
                    ButtonSegment(
                      value: AssignmentView.list,
                      label: Text('リスト'),
                      icon: Icon(Icons.view_list_outlined),
                    ),
                    ButtonSegment(
                      value: AssignmentView.calendar,
                      label: Text('カレンダー'),
                      icon: Icon(Icons.calendar_month_outlined),
                    ),
                  ],
                  selected: {view},
                  onSelectionChanged: (s) =>
                      ref.read(assignmentViewProvider.notifier).state =
                          s.first,
                ),
              ),
              IconButton(
                tooltip: 'CLE添付ファイル一覧',
                icon: const Icon(Icons.folder_open_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AttachmentsScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (view == AssignmentView.list && dateFilter != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InputChip(
                avatar: const Icon(Icons.filter_alt_outlined, size: 16),
                label: Text('${dateLabel(dateFilter)} の課題'),
                onDeleted: () => ref
                    .read(assignmentDateFilterProvider.notifier)
                    .state = null,
              ),
            ),
          ),
        Expanded(
          child: view == AssignmentView.list
              ? _AssignmentListView(dateFilter: dateFilter)
              : const _AssignmentCalendarView(),
        ),
      ],
    );
  }
}

/// 日付ごとにグルーピングされた課題リスト
class _AssignmentListView extends ConsumerWidget {
  const _AssignmentListView({this.dateFilter});

  final DateTime? dateFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(assignmentsProvider);
    final filtered = dateFilter == null
        ? [...all]
        : all.where((a) => isSameDay(a.dueDate, dateFilter)).toList();
    filtered.sort((a, b) => a.dueDate.compareTo(b.dueDate));

    if (filtered.isEmpty) {
      return Center(
        child: Text(
          '課題はありません',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      );
    }

    // 日付ごとにグルーピング
    final groups = <DateTime, List<Assignment>>{};
    for (final a in filtered) {
      groups.putIfAbsent(dateOnly(a.dueDate), () => []).add(a);
    }
    final days = groups.keys.toList()..sort();
    final today = dateOnly(DateTime.now());

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final day in days) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              day == today ? '${dateLabel(day)}（今日）' : dateLabel(day),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: day == today
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
            ),
          ),
          for (final a in groups[day]!) AssignmentCard(assignment: a),
        ],
      ],
    );
  }
}

/// 課題カレンダー。日付タップで対象日のリスト表示に遷移する。
class _AssignmentCalendarView extends ConsumerStatefulWidget {
  const _AssignmentCalendarView();

  @override
  ConsumerState<_AssignmentCalendarView> createState() =>
      _AssignmentCalendarViewState();
}

class _AssignmentCalendarViewState
    extends ConsumerState<_AssignmentCalendarView> {
  DateTime _focusedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(assignmentsProvider);
    final selectedFilter = ref.watch(assignmentDateFilterProvider);
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();

    return ListView(
      children: [
        TableCalendar<Assignment>(
          locale: 'ja_JP',
          firstDay: DateTime(now.year - 1, 1, 1),
          lastDay: DateTime(now.year + 1, 12, 31),
          focusedDay: _focusedDay,
          startingDayOfWeek: StartingDayOfWeek.monday,
          calendarFormat: CalendarFormat.month,
          availableCalendarFormats: const {CalendarFormat.month: '月'},
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
          ),
          selectedDayPredicate: (day) => isSameDay(day, selectedFilter),
          eventLoader: (day) =>
              assignments.where((a) => isSameDay(a.dueDate, day)).toList(),
          onDaySelected: (selected, focused) {
            // タップした日のリスト表示へ遷移
            ref.read(assignmentDateFilterProvider.notifier).state =
                dateOnly(selected);
            ref.read(assignmentViewProvider.notifier).state =
                AssignmentView.list;
          },
          onPageChanged: (focused) => _focusedDay = focused,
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
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'マーカーの数はその日が期限の課題数です。日付をタップするとリスト表示に切り替わります。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }
}
