import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../core/utils.dart';
import '../../models/notice.dart';
import '../../models/settings.dart';
import '../../providers/notice_providers.dart';
import '../../providers/settings_providers.dart';
import '../../services/gemini_service.dart';
import '../../services/notification_service.dart';

/// 掲示画面（一番右タブ）:
/// KOAN準拠のカテゴリタブ・検索・ブックマーク・既読管理・通知・AI自動振り分け
class NoticesScreen extends ConsumerStatefulWidget {
  const NoticesScreen({super.key});

  @override
  ConsumerState<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends ConsumerState<NoticesScreen> {
  final _searchController = TextEditingController();
  final _conditionController = TextEditingController();
  bool _aiCardExpanded = false;

  @override
  void dispose() {
    _searchController.dispose();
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
    try {
      final count =
          await ref.read(noticesProvider.notifier).classifyWithAi(condition);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$count件の掲示に「重要」バッジを付与しました')),
      );
    } on GeminiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _openNoticeNotificationSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _NoticeNotificationSheet(),
    );
  }

  void _showDetail(String noticeId) {
    ref.read(noticesProvider.notifier).markRead(noticeId);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _NoticeDetailSheet(noticeId: noticeId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notices = ref.watch(filteredNoticesProvider);
    final tab = ref.watch(noticeTabProvider);
    final bookmarkOnly = ref.watch(noticeBookmarkFilterProvider);
    final classifying = ref.watch(aiClassifyingProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      children: [
        // ------------------------------------------ 検索 + 掲示通知設定
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'キーワードで検索',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(noticeSearchQueryProvider.notifier)
                                  .state = '';
                              setState(() {});
                            },
                          ),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    ref.read(noticeSearchQueryProvider.notifier).state =
                        value;
                    setState(() {});
                  },
                ),
              ),
              IconButton(
                tooltip: '掲示の通知設定',
                icon: const Icon(Icons.notifications_active_outlined),
                onPressed: _openNoticeNotificationSettings,
              ),
            ],
          ),
        ),

        // ------------------------------------------ AI自動振り分け
        Card(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            children: [
              ListTile(
                dense: true,
                leading: Icon(Icons.filter_alt_outlined,
                    color: scheme.primary),
                title: Text(
                  'AI自動振り分け',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                trailing: Icon(
                  _aiCardExpanded ? Icons.expand_less : Icons.expand_more,
                ),
                onTap: () =>
                    setState(() => _aiCardExpanded = !_aiCardExpanded),
              ),
              if (_aiCardExpanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Column(
                    children: [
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
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.filter_alt, size: 18),
                          label:
                              Text(classifying ? '判定中...' : '重要度を自動判定'),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // ------------------------------------------ カテゴリタブ（KOAN準拠）
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              ChoiceChip(
                label: const Text('すべて'),
                selected: tab == null,
                onSelected: (_) =>
                    ref.read(noticeTabProvider.notifier).state = null,
              ),
              const SizedBox(width: 8),
              FilterChip(
                avatar: Icon(
                  bookmarkOnly ? Icons.bookmark : Icons.bookmark_outline,
                  size: 16,
                ),
                label: const Text('ブックマーク'),
                selected: bookmarkOnly,
                onSelected: (v) => ref
                    .read(noticeBookmarkFilterProvider.notifier)
                    .state = v,
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                avatar: const Icon(Icons.star, size: 16),
                label: const Text('重要'),
                selected: tab == 'important',
                onSelected: (_) => ref
                    .read(noticeTabProvider.notifier)
                    .state = 'important',
              ),
              for (final category in NoticeCategory.values) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(category.label),
                  selected: tab == category,
                  onSelected: (_) =>
                      ref.read(noticeTabProvider.notifier).state = category,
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
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: notices.length,
                  itemBuilder: (context, index) {
                    final notice = notices[index];
                    return _NoticeCard(
                      notice: notice,
                      onTap: () => _showDetail(notice.id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// 掲示1件分のカード。
/// 既読チェックボックス・ブックマークボタン付き。休講・教室変更は強調表示。
class _NoticeCard extends ConsumerWidget {
  const _NoticeCard({required this.notice, required this.onTap});

  final Notice notice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final emphasized = notice.category.isEmphasized;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color:
          emphasized ? notice.category.color.withValues(alpha: 0.06) : null,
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
          padding: const EdgeInsets.fromLTRB(4, 4, 8, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 既読 / 未読チェックボックス
              Tooltip(
                message: notice.isRead ? '既読（タップで未読に戻す）' : '未読（タップで既読にする）',
                child: Checkbox(
                  value: notice.isRead,
                  onChanged: (_) => ref
                      .read(noticesProvider.notifier)
                      .toggleRead(notice.id),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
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
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        notice.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: notice.isRead
                              ? FontWeight.normal
                              : FontWeight.bold,
                          color: notice.isRead
                              ? scheme.onSurfaceVariant
                              : null,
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
              // ブックマーク
              IconButton(
                tooltip: notice.isBookmarked ? 'ブックマーク解除' : 'ブックマーク',
                icon: Icon(
                  notice.isBookmarked
                      ? Icons.bookmark
                      : Icons.bookmark_outline,
                  color: notice.isBookmarked ? scheme.primary : null,
                ),
                onPressed: () => ref
                    .read(noticesProvider.notifier)
                    .toggleBookmark(notice.id),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 掲示詳細シート: 既読切替・ブックマーク・再通知・KOANで開く
class _NoticeDetailSheet extends ConsumerWidget {
  const _NoticeDetailSheet({required this.noticeId});

  final String noticeId;

  Future<void> _snooze(
      BuildContext context, WidgetRef ref, Notice notice) async {
    final now = DateTime.now();
    final selected = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text(
                '再通知のタイミング',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.snooze),
              title: const Text('10分後'),
              onTap: () => Navigator.of(sheetContext)
                  .pop(now.add(const Duration(minutes: 10))),
            ),
            ListTile(
              leading: const Icon(Icons.snooze),
              title: const Text('1時間後'),
              onTap: () => Navigator.of(sheetContext)
                  .pop(now.add(const Duration(hours: 1))),
            ),
            ListTile(
              leading: const Icon(Icons.snooze),
              title: const Text('3時間後'),
              onTap: () => Navigator.of(sheetContext)
                  .pop(now.add(const Duration(hours: 3))),
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: const Text('明日の朝9時'),
              onTap: () => Navigator.of(sheetContext).pop(
                DateTime(now.year, now.month, now.day + 1, 9),
              ),
            ),
          ],
        ),
      ),
    );
    if (selected == null || !context.mounted) return;

    await NotificationService.instance.scheduleNoticeReminder(
      notice: notice,
      at: selected,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${dateTimeLabel(selected)} に再通知します')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref
        .watch(noticesProvider)
        .where((n) => n.id == noticeId)
        .firstOrNull;
    if (notice == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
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
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const Divider(height: 32),
            Text(
              notice.body,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.7),
            ),
            const SizedBox(height: 24),

            // アクション行: 既読切替 / ブックマーク / 再通知
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  avatar: Icon(
                    notice.isRead
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                    size: 16,
                  ),
                  label: Text(notice.isRead ? '既読' : '未読'),
                  selected: notice.isRead,
                  onSelected: (_) => ref
                      .read(noticesProvider.notifier)
                      .toggleRead(notice.id),
                ),
                FilterChip(
                  avatar: Icon(
                    notice.isBookmarked
                        ? Icons.bookmark
                        : Icons.bookmark_outline,
                    size: 16,
                  ),
                  label: const Text('ブックマーク'),
                  selected: notice.isBookmarked,
                  onSelected: (_) => ref
                      .read(noticesProvider.notifier)
                      .toggleBookmark(notice.id),
                ),
                ActionChip(
                  avatar: const Icon(Icons.snooze, size: 16),
                  label: const Text('再通知'),
                  onPressed: () => _snooze(context, ref, notice),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    openExternalUrl(context, AppConstants.koanUrl),
                icon: const Icon(Icons.open_in_new),
                label: const Text('KOANで開く'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 掲示のプッシュ通知設定シート
class _NoticeNotificationSheet extends ConsumerStatefulWidget {
  const _NoticeNotificationSheet();

  @override
  ConsumerState<_NoticeNotificationSheet> createState() =>
      _NoticeNotificationSheetState();
}

class _NoticeNotificationSheetState
    extends ConsumerState<_NoticeNotificationSheet> {
  late bool _enabled;
  late bool _importantOnly;

  @override
  void initState() {
    super.initState();
    final s = ref.read(noticeNotificationSettingsProvider);
    _enabled = s.enabled;
    _importantOnly = s.importantOnly;
  }

  Future<void> _save() async {
    await ref.read(noticeNotificationSettingsProvider.notifier).save(
          NoticeNotificationSettings(
            enabled: _enabled,
            importantOnly: _importantOnly,
          ),
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('掲示の通知設定を保存しました')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '掲示の通知設定',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'AI自動振り分けで重要と判定された掲示のプッシュ通知と、各掲示の再通知（スヌーズ）の設定です。',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('掲示のプッシュ通知'),
            subtitle: const Text('重要と判定された掲示を通知します'),
            value: _enabled,
            onChanged: (v) => setState(() => _enabled = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('重要バッジ付きのみ通知'),
            subtitle: const Text('OFFにするとすべての新着掲示を通知対象にします'),
            value: _importantOnly,
            onChanged: _enabled
                ? (v) => setState(() => _importantOnly = v)
                : null,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('保存する'),
            ),
          ),
        ],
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
