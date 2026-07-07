import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../core/utils.dart';
import '../../models/notice.dart';
import '../../providers/notice_providers.dart';
import '../../providers/session_providers.dart';
import '../../services/gemini_service.dart';
import '../../services/session_manager.dart';
import '../auth/webview_login_screen.dart';

/// 掲示画面（一番右タブ）:
/// KOAN準拠の12タブ・検索・ブックマーク・既読管理・AI自動振り分け。
/// 「重要」タブはAI重要判定またはブックマークを統合表示する専用タブ。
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
        SnackBar(content: Text('$count件の掲示を「重要」に振り分けました')),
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

  void _showDetail(String noticeId) {
    ref.read(noticeFlagsProvider.notifier).markRead(noticeId);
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
    final conn = ref.watch(connectionStateProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
                'KOANに未ログインです。\nログインすると掲示を取得します。',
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

    final noticesAsync = ref.watch(noticesProvider);
    final notices = ref.watch(filteredNoticesProvider);
    final tab = ref.watch(noticeTabProvider);
    final classifying = ref.watch(aiClassifyingProvider);

    return Column(
      children: [
        // 検索
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
                        ref.read(noticeSearchQueryProvider.notifier).state =
                            '';
                        setState(() {});
                      },
                    ),
              border: const OutlineInputBorder(),
            ),
            onChanged: (value) {
              ref.read(noticeSearchQueryProvider.notifier).state = value;
              setState(() {});
            },
          ),
        ),

        // AI自動振り分け
        Card(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            children: [
              ListTile(
                dense: true,
                leading:
                    Icon(Icons.filter_alt_outlined, color: scheme.primary),
                title: Text(
                  'AI自動振り分け',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('条件に合う掲示を「重要」タブに集約します'),
                trailing: Icon(
                    _aiCardExpanded ? Icons.expand_less : Icons.expand_more),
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
                          hintText: '条件・キーワード（例: 休講 奨学金 試験）',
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

        // カテゴリタブ（KOAN準拠の12タブ）
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              // 「重要」= AI重要判定 or ブックマーク の統合専用タブ
              ChoiceChip(
                avatar: Icon(
                  Icons.star,
                  size: 16,
                  color: tab == 'important' ? Colors.amber.shade800 : null,
                ),
                label: const Text('重要'),
                selected: tab == 'important',
                onSelected: (_) =>
                    ref.read(noticeTabProvider.notifier).state = 'important',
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

        // 掲示リスト
        Expanded(
          child: noticesAsync.isLoading
              ? const Center(child: CircularProgressIndicator())
              : noticesAsync.hasError
                  ? _ErrorView(
                      message: '${noticesAsync.error}',
                      onRetry: () => ref.invalidate(noticesProvider),
                    )
                  : notices.isEmpty
                      ? Center(
                          child: Text(
                            tab == 'important'
                                ? '重要な掲示はまだありません\n（AI自動振り分け・ブックマークで追加）'
                                : '該当する掲示はありません',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () =>
                              ref.read(noticesProvider.notifier).refresh(),
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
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
        ),
      ],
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
            Text(message, textAlign: TextAlign.center),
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

/// 掲示カード。既読チェックボックス・ブックマークボタン付き。授業掲示は強調表示。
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
              Tooltip(
                message: notice.isRead ? '既読（タップで未読に戻す）' : '未読（タップで既読にする）',
                child: Checkbox(
                  value: notice.isRead,
                  onChanged: (_) => ref
                      .read(noticeFlagsProvider.notifier)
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
              IconButton(
                tooltip: notice.isBookmarked ? 'ブックマーク解除' : 'ブックマーク',
                icon: Icon(
                  notice.isBookmarked
                      ? Icons.bookmark
                      : Icons.bookmark_outline,
                  color: notice.isBookmarked ? scheme.primary : null,
                ),
                onPressed: () => ref
                    .read(noticeFlagsProvider.notifier)
                    .toggleBookmark(notice.id),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 掲示詳細シート: 既読切替・ブックマーク・KOANで開く（再通知機能は廃止）
class _NoticeDetailSheet extends ConsumerWidget {
  const _NoticeDetailSheet({required this.noticeId});

  final String noticeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref
        .watch(mergedNoticesProvider)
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
                      .read(noticeFlagsProvider.notifier)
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
                      .read(noticeFlagsProvider.notifier)
                      .toggleBookmark(notice.id),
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
