import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils.dart';
import '../models/assignment.dart';
import '../providers/assignment_providers.dart';
import '../screens/assignments/assignment_detail_screen.dart';

/// 課題1件分のカード。科目名を目立つバッジで表示し、右側チップでステータス変更。
class AssignmentCard extends ConsumerWidget {
  const AssignmentCard({
    super.key,
    required this.assignment,
    this.showDate = false,
  });

  final Assignment assignment;

  /// true なら期限を「日付+時刻」で表示
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = assignment;
    final theme = Theme.of(context);
    final overdue = !a.isDone && a.dueDate.isBefore(DateTime.now());
    final subColor = theme.colorScheme.onSurfaceVariant;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AssignmentDetailScreen(assignmentId: a.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 64,
                decoration: BoxDecoration(
                  color: a.status.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 科目名バッジ（何の授業の課題かをひと目で）
                    _CourseBadge(course: a.courseName),
                    const SizedBox(height: 4),
                    Text(
                      a.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 14,
                          color: overdue ? theme.colorScheme.error : subColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          overdue
                              ? '期限切れ'
                              : showDate
                                  ? dateTimeLabel(a.dueDate)
                                  : '${timeLabel(a.dueDate)} まで',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color:
                                overdue ? theme.colorScheme.error : subColor,
                            fontWeight: overdue ? FontWeight.bold : null,
                          ),
                        ),
                        if (a.score != null) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${a.score}/${a.maxScore}点',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(assignment: a),
            ],
          ),
        ),
      ),
    );
  }
}

/// 科目名バッジ（ソリッド背景＋白抜き）
class _CourseBadge extends StatelessWidget {
  const _CourseBadge({required this.course});

  final String course;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.menu_book, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            course,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// タップでステータスを循環させるチップ
class _StatusChip extends ConsumerWidget {
  const _StatusChip({required this.assignment});

  final Assignment assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = assignment.status;
    return Tooltip(
      message: 'タップでステータス変更',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () =>
            ref.read(assignmentsProvider.notifier).cycleStatus(assignment.id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: s.color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(s.icon, size: 14, color: s.color),
              const SizedBox(width: 4),
              Text(
                s.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: s.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
