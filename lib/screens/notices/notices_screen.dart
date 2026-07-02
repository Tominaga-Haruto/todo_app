import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../core/utils.dart';
import '../../models/notice.dart';
import '../../providers/notice_providers.dart';

/// 掲示画面（一番右タブ）: KOAN掲示リスト、絞り込み、AI自動振り分け
class NoticesScreen extends ConsumerStatefulWidget {
  const NoticesScreen({super.key});

  @override
  ConsumerState<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends ConsumerState<NoticesScreen> {
  final _conditionController = TextEditingController();

  @override
  void dispose() {
    _conditionController.dispose();
    super.dispose();
  }

  Future<void> _runAiClassify() async {
    final condition = _conditionController.text.trim();
    if (condition.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('重要にしたい条件やキーワードを入力してください')),
      );
      return;
    }
    final count =
        await ref.read(noticesProvider.notifier).classifyWithAi(condition);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$count件の掲示に「重要」バッジを付与しました')),
    );
  }

  void _showDetail(Notice notice) {
    ref.read(noticesProvider.notifier).markRead(notice.id);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _CategoryBadge(category: notice.category),
                    if (notice.isImportant) ...[
                      const SizedBox(width: 6),
                      const _ImportantBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  notice.title,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  '掲載日: ${dateTimeLabel(notice.postedAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Divider(height: 32),
                Text(
                  notice.body,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.7),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        openExternalUrl(sheetContext, AppConstants.koanUrl),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('KOANで開く'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final notices = ref.watch(filteredNoticesProvider);
    final filter = ref.watch(noticeFilterProvider);
    final classifying = ref.watch(aiClassifyingProvider);
    final theme = Theme.of(context);

    return Column(
      children: [
        // ------------------------------------------ AI自動振り分けカード
        Card(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'AI自動振り分け（Gemini）',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _conditionController,
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: '重要にしたい条件・キーワード（例: 休講 奨学金 試験）',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: classifying ? null : _runAiClassify,
                    icon: classifying
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child:
                                CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome, size: 18),
                    label: Text(classifying ? 'AIが判定中...' : '重要度を自動判定'),
                  ),
                ),
              ],
            ),
          ),
        ),
        // ------------------------------------------------ 絞り込みチップ
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              ChoiceChip(
                label: const Text('すべて'),
                selected: filter == null,
                onSelected: (_) =>
                    ref.read(noticeFilterProvider.notifier).state = null,
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                avatar: const Icon(Icons.star, size: 16),
                label: const Text('重要'),
                selected: filter == 'important',
                onSelected: (_) => ref
                    .read(noticeFilterProvider.notifier)
                    .state = 'important',
              ),
              for (final category in NoticeCategory.values) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(category.label),
                  selected: filter == category,
                  onSelected: (_) => ref
                      .read(noticeFilterProvider.notifier)
                      .state = category,
                ),
              ],
            ],
          ),
        ),
        // ------------------------------------------------ 掲示リスト
        Expanded(
          child: notices.isEmpty
              ? Center(
                  child: Text(
                    '該当する掲示はありません',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: notices.length,
                  itemBuilder: (context, index) {
                    final notice = notices[index];
                    return _NoticeCard(
                      notice: notice,
                      onTap: () => _showDetail(notice),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// 掲示1件分のカード。休講・教室変更は色付きで強調表示。
class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice, required this.onTap});

  final Notice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final emphasized = notice.category.isEmphasized;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: emphasized
          ? notice.category.color.withValues(alpha: 0.06)
          : null,
      shape: emphasized
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: notice.category.color, width: 1.2),
            )
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _CategoryBadge(category: notice.category),
                  if (notice.isImportant) ...[
                    const SizedBox(width: 6),
                    const _ImportantBadge(),
                  ],
                  const Spacer(),
                  Text(
                    dateLabel(notice.postedAt),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  if (!notice.isRead) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                notice.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight:
                      notice.isRead ? FontWeight.normal : FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                notice.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final NoticeCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: category.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 12, color: category.color),
          const SizedBox(width: 3),
          Text(
            category.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: category.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportantBadge extends StatelessWidget {
  const _ImportantBadge();

  @override
  Widget build(BuildContext context) {
    final color = Colors.amber.shade800;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            '重要',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
