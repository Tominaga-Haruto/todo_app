import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/utils.dart';
import '../../models/assignment.dart';
import '../../providers/assignment_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/assignment_card.dart';
import '../../widgets/calendar_event_labels.dart';
import '../../widgets/link_settings_sheet.dart';
import 'attachments_screen.dart';

/// 課題画面（左タブ）: リスト / カレンダーのトグル切り替え
class AssignmentsScreen extends ConsumerWidget {
  const AssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linkSettings = ref.watch(linkSettingsProvider);
    final assignmentsAsync = ref.watch(assignmentsProvider);
    final view = ref.watch(assignmentViewProvider);
    final dateFilter = ref.watch(assignmentDateFilterProvider);

    // CLE未連携の場合は設定を促す
    if (!linkSettings.cleConnected) {
      return _SetupPrompt(
        message: 'CLEのカレンダー共有URL（.ics）が未設定です。\n連携すると課題を自動取得します。',
        onOpenSettings: () => _openLinkSettings(context),
      );
    }

    return assignmentsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ErrorView(
        message: '$error',
        onRetry: () => ref.invalidate(assignmentsProvider),
      ),
      data: (assignments) => Column(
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
                    onSelectionChanged: (s) => ref
                        .read(assignmentViewProvider.notifier)
                        .state = s.first,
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
                ? _AssignmentListView(
                    assignments: assignments,
                    dateFilter: dateFilter,
                  )
                : _AssignmentCalendarView(assignments: assignments),
          ),
        ],
      ),
    );
  }

  static void _openLinkSettings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const LinkSettingsSheet(),
    );
  }
}

class _SetupPrompt extends StatelessWidget {
  const _SetupPrompt({required this.message, required this.onOpenSettings});

  final String message;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.link_off,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('連携設定を開く'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('再試行'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 日付ごとにグルーピングされた課題リスト
class _AssignmentListView extends ConsumerWidget {
  const _AssignmentListView({required this.assignments, this.dateFilter});

  final List<Assignment> assignments;
  final DateTime? dateFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtered = dateFilter == null
        ? [...assignments]
        : assignments
            .where((a) => isSameDay(a.dueDate, dateFilter))
            .toList();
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

    return RefreshIndicator(
      onRefresh: () => ref.read(assignmentsProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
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
      ),
    );
  }
}

/// 課題カレンダー。予定はドットではなく課題名テキストで直接表示する。
/// 日付タップで対象日のリスト表示に遷移する。
class _AssignmentCalendarView extends ConsumerStatefulWidget {
  const _AssignmentCalendarView({required this.assignments});

  final List<Assignment> assignments;

  @override
  ConsumerState<_AssignmentCalendarView> createState() =>
      _AssignmentCalendarViewState();
}

class _AssignmentCalendarViewState
    extends ConsumerState<_AssignmentCalendarView> {
  DateTime _focusedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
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
          rowHeight: 64,
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
          ),
          selectedDayPredicate: (day) => isSameDay(day, selectedFilter),
          eventLoader: (day) => widget.assignments
              .where((a) => isSameDay(a.dueDate, day))
              .toList(),
          onDaySelected: (selected, focused) {
            // タップした日のリスト表示へ遷移
            ref.read(assignmentDateFilterProvider.notifier).state =
                dateOnly(selected);
            ref.read(assignmentViewProvider.notifier).state =
                AssignmentView.list;
          },
          onPageChanged: (focused) => _focusedDay = focused,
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
            // ドットの代わりに課題名テキストをセルに直接表示
            markerBuilder: (context, day, events) => buildCalendarEventLabels(
              context: context,
              events: events,
              labelOf: (e) => (e as Assignment?)?.title ?? '',
              colorOf: (e) =>
                  (e as Assignment?)?.status.color ?? scheme.primary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '日付をタップすると、その日の課題リストに切り替わります。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }
}
