import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../core/utils.dart';
import '../../models/assignment.dart';
import '../../providers/assignment_providers.dart';
import '../../providers/settings_providers.dart';

/// 課題詳細画面: ステータス管理・CLE評価・添付ファイル
class AssignmentDetailScreen extends ConsumerWidget {
  const AssignmentDetailScreen({super.key, required this.assignmentId});

  final String assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref
        .watch(assignmentsProvider)
        .firstWhere((x) => x.id == assignmentId);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final remaining = a.dueDate.difference(now);

    return Scaffold(
      appBar: AppBar(title: const Text('課題詳細')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ------------------------------------------------ タイトル
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  a.source,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  a.courseName,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            a.title,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // ------------------------------------------------ 期限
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
                  ? const Text('提出済み')
                  : Text(
                      formatCountdown(remaining),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 16),

          // ------------------------------------------------ ステータス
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

          // ------------------------------------------------ CLE評価
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                Icons.grade_outlined,
                color: a.score != null ? Colors.amber.shade700 : null,
              ),
              title: const Text('CLE評価'),
              trailing: Text(
                a.score != null ? '${a.score} / ${a.maxScore} 点' : '未採点',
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

          // ------------------------------------------------ 説明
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

          // ------------------------------------------------ 添付ファイル
          if (a.attachments.isNotEmpty) ...[
            Text(
              '添付ファイル（${a.attachments.length}）',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final f in a.attachments)
                    ListTile(
                      leading: Icon(f.icon, color: scheme.primary),
                      title: Text(
                        f.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(f.sizeLabel),
                      trailing: IconButton(
                        tooltip: 'ダウンロード',
                        icon: const Icon(Icons.download_outlined),
                        onPressed: () =>
                            ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text('「${f.name}」をダウンロードしました（モック）'),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ------------------------------------------------ CLEで開く
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => openExternalUrl(context, AppConstants.cleUrl),
              icon: const Icon(Icons.open_in_new),
              label: const Text('CLEで課題ページを開く'),
            ),
          ),
        ],
      ),
    );
  }
}
