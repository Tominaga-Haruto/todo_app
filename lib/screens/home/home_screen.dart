import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../core/utils.dart';
import '../../models/assignment.dart';
import '../../providers/assignment_providers.dart';
import '../../providers/lecture_providers.dart';
import '../../providers/settings_providers.dart';
import '../../widgets/assignment_card.dart';
import '../../widgets/lecture_tile.dart';
import '../../widgets/link_settings_sheet.dart';
import '../../widgets/section_header.dart';

/// ホーム画面（中央タブ）: 今日の課題・授業、締切カウントダウン、外部リンク
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final assignmentsAsync = ref.watch(assignmentsProvider);
    final lecturesAsync = ref.watch(lecturesProvider);
    final todayAssignments = ref.watch(todayAssignmentsProvider);
    final todayLectures = ref.watch(todayLecturesProvider);
    final upcoming = ref.watch(upcomingAssignmentsProvider);
    final linkSettings = ref.watch(linkSettingsProvider);
    final theme = Theme.of(context);

    final isSyncing = (assignmentsAsync.isLoading && linkSettings.cleConnected) ||
        (lecturesAsync.isLoading && linkSettings.koanConnected);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(assignmentsProvider);
        ref.invalidate(lecturesProvider);
        ref.invalidate(googleEventsProvider);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateLabel(now),
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '今日の課題 ${todayAssignments.length}件・授業 ${todayLectures.length}コマ',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (isSyncing)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: LinearProgressIndicator(),
            ),

          // 連携未設定の案内
          if (!linkSettings.koanConnected && !linkSettings.cleConnected)
            _SetupPromptCard(
              onOpenSettings: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                useSafeArea: true,
                builder: (_) => const LinkSettingsSheet(),
              ),
            ),

          // 取得エラーの表示
          if (assignmentsAsync.hasError)
            _ErrorCard(
              title: 'CLEの取得に失敗しました',
              message: '${assignmentsAsync.error}',
              onRetry: () => ref.invalidate(assignmentsProvider),
            ),
          if (lecturesAsync.hasError)
            _ErrorCard(
              title: 'KOANの取得に失敗しました',
              message: '${lecturesAsync.error}',
              onRetry: () => ref.invalidate(lecturesProvider),
            ),

          // ------------------------------------------ 締切カウントダウン
          const SectionHeader('締切カウントダウン'),
          if (upcoming.isEmpty)
            const _EmptyCard(message: '未提出の課題はありません')
          else ...[
            _CountdownCard(assignment: upcoming.first, now: now),
            if (upcoming.length > 1)
              Card(
                margin:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      for (final a in upcoming.skip(1).take(2))
                        _MiniCountdownRow(assignment: a, now: now),
                    ],
                  ),
                ),
              ),
          ],

          // ------------------------------------------------ 今日の課題
          SectionHeader(
            '今日の課題',
            trailing: Text('${todayAssignments.length}件'),
          ),
          if (todayAssignments.isEmpty)
            const _EmptyCard(message: '今日が期限の課題はありません')
          else
            for (final a in todayAssignments) AssignmentCard(assignment: a),

          // ------------------------------------------------ 今日の授業
          SectionHeader(
            '今日の授業',
            trailing: Text('${todayLectures.length}コマ'),
          ),
          if (todayLectures.isEmpty)
            const _EmptyCard(message: '今日の授業はありません')
          else
            for (final l in todayLectures) LectureTile(lecture: l),

          // ------------------------------------------------ 外部リンク
          const SectionHeader('外部リンク'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 3.4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: const [
                _LinkButton(
                  icon: Icons.account_circle_outlined,
                  label: 'マイハンダイ',
                  url: AppConstants.myHandaiUrl,
                ),
                _LinkButton(
                  icon: Icons.mail_outline,
                  label: 'OUMail',
                  url: AppConstants.ouMailUrl,
                ),
                _LinkButton(
                  icon: Icons.school_outlined,
                  label: 'KOAN',
                  url: AppConstants.koanUrl,
                ),
                _LinkButton(
                  icon: Icons.laptop_mac_outlined,
                  label: 'CLE',
                  url: AppConstants.cleUrl,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupPromptCard extends StatelessWidget {
  const _SetupPromptCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'KOAN / CLE が未連携です',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'カレンダー共有URL（.ics）を設定すると、課題と授業日程を自動取得します。',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: const Text('連携設定を開く'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onErrorContainer),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onRetry,
                child: const Text('再試行'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 一番近い締切の大きなカウントダウンカード
class _CountdownCard extends StatelessWidget {
  const _CountdownCard({required this.assignment, required this.now});

  final Assignment assignment;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final remaining = assignment.dueDate.difference(now);
    final urgent = remaining < const Duration(hours: 6);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: urgent ? scheme.errorContainer : scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: urgent ? scheme.error : scheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  '次の締切',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: urgent ? scheme.error : scheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              assignment.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              assignment.courseName,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Text(
              formatCountdown(remaining),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: urgent ? scheme.error : scheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '期限: ${dateTimeLabel(assignment.dueDate)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// 2件目以降の小さなカウントダウン行
class _MiniCountdownRow extends StatelessWidget {
  const _MiniCountdownRow({required this.assignment, required this.now});

  final Assignment assignment;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${assignment.title}（${assignment.courseName}）',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatCountdown(assignment.dueDate.difference(now)),
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            message,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.url,
  });

  final IconData icon;
  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: () => openExternalUrl(context, url),
      icon: Icon(icon, size: 18),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
