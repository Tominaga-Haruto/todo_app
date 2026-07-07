import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../core/utils.dart';
import '../../models/assignment.dart';
import '../../providers/assignment_providers.dart';
import '../../providers/settings_providers.dart';

/// 課題詳細画面: 科目名・ステータス管理・CLE評価
class AssignmentDetailScreen extends ConsumerWidget {
  const AssignmentDetailScreen({super.key, required this.assignmentId});

  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments =
        ref.watch(assignmentsProvider).valueOrNull ?? const <Assignment>[];
    final a = assignments.where((x) => x.id == assignmentId).firstOrNull;
    if (a == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('課題詳細')),
        body: const Center(child: Text('この課題は見つかりませんでした')),
      );
    }

    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final remaining = a.dueDate.difference(now);

    return Scaffold(
      appBar: AppBar(title: const Text('課題詳細')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 科目名を目立たせて表示
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.menu_book, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  a.courseName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            a.title,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          Card(
            margin: EdgeInsets.zero,
            color: a.isDone
                ? null
                : remaining.isNegative
                    ? scheme.errorContainer
                    : scheme.primaryContainer,
            child: ListTile(
              leading: const Icon(Icons.schedule),
              title: Text('期限: ${dateTimeLabel(a.dueDate)}'),
              subtitle: a.isDone
                  ? const Text('完了済み')
                  : Text(
                      formatCountdown(remaining),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            '進捗ステータス',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SegmentedButton<AssignmentStatus>(
            segments: [
              for (final s in AssignmentStatus.values)
                ButtonSegment(
                  value: s,
                  label: Text(s.label),
                  icon: Icon(s.icon, size: 16),
                ),
            ],
            selected: {a.status},
            onSelectionChanged: (sel) => ref
                .read(assignmentsProvider.notifier)
                .updateStatus(a.id, sel.first),
          ),
          const SizedBox(height: 16),

          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                Icons.grade_outlined,
                color: a.score != null ? Colors.amber.shade700 : null,
              ),
              title: const Text('CLE評価'),
              subtitle: a.score == null
                  ? const Text('未採点、またはCLE上で確認してください')
                  : null,
              trailing: Text(
                a.score != null ? '${a.score} / ${a.maxScore} 点' : '—',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: a.score != null
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (a.description.isNotEmpty) ...[
            Text(
              '課題内容',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              a.description,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
            const SizedBox(height: 16),
          ],

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => openExternalUrl(
                context,
                a.url.isNotEmpty ? a.url : AppConstants.cleUrl,
              ),
              icon: const Icon(Icons.open_in_new),
              label: const Text('CLEで課題ページを開く'),
            ),
          ),
        ],
      ),
    );
  }
}
