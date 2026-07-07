import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/lecture_providers.dart';
import '../providers/service_providers.dart';
import '../providers/session_providers.dart';
import '../services/google_calendar_service.dart';
import '../services/session_manager.dart';
import '../screens/auth/webview_login_screen.dart';

/// ヘッダーの歯車ボタンから開く連携設定シート。
/// KOAN / CLE のWebViewログインと、GoogleカレンダーのOAuth連携を管理する。
class LinkSettingsSheet extends ConsumerWidget {
  const LinkSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final conn = ref.watch(connectionStateProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '連携設定',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'KOAN / CLE はログイン画面で認証すると、以降は自動でデータを取得します。'
              'Googleカレンダーはアカウント連携で予定を統合表示します。',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),

            _ScrapeServiceTile(
              target: ScrapeTarget.koan,
              name: 'KOAN',
              subtitle: '授業日程・掲示を取得',
              connected: conn.koan,
            ),
            const SizedBox(height: 12),
            _ScrapeServiceTile(
              target: ScrapeTarget.cle,
              name: 'CLE',
              subtitle: '課題・期限を取得',
              connected: conn.cle,
            ),
            const SizedBox(height: 12),
            const _GoogleTile(),
          ],
        ),
      ),
    );
  }
}

/// KOAN/CLE のログイン・ログアウトタイル
class _ScrapeServiceTile extends ConsumerWidget {
  const _ScrapeServiceTile({
    required this.target,
    required this.name,
    required this.subtitle,
    required this.connected,
  });

  final ScrapeTarget target;
  final String name;
  final String subtitle;
  final bool connected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statusColor =
        connected ? const Color(0xFF2E7D32) : theme.colorScheme.outline;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: statusColor.withValues(alpha: 0.15),
              child: Icon(
                connected ? Icons.check_circle : Icons.school_outlined,
                color: statusColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        connected ? 'ログイン済み' : '未ログイン',
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: statusColor),
                      ),
                    ],
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (connected)
              TextButton(
                onPressed: () async {
                  await ref
                      .read(connectionProvider.notifier)
                      .disconnect(target);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$name からログアウトしました')),
                  );
                },
                child: const Text('ログアウト'),
              )
            else
              FilledButton.tonal(
                onPressed: () => openWebViewLogin(context, target),
                child: const Text('ログイン'),
              ),
          ],
        ),
      ),
    );
  }
}

/// GoogleカレンダーOAuthタイル
class _GoogleTile extends ConsumerStatefulWidget {
  const _GoogleTile();

  @override
  ConsumerState<_GoogleTile> createState() => _GoogleTileState();
}

class _GoogleTileState extends ConsumerState<_GoogleTile> {
  bool _busy = false;

  Future<void> _connect() async {
    setState(() => _busy = true);
    try {
      final ok = await ref.read(googleCalendarServiceProvider).signIn();
      if (ok) {
        await ref.read(connectionProvider.notifier).onGoogleChanged();
        ref.invalidate(googleEventsProvider);
      }
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Googleカレンダーと連携しました')),
        );
      }
    } on GoogleCalendarException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnect() async {
    setState(() => _busy = true);
    await ref.read(googleCalendarServiceProvider).signOut();
    await ref.read(connectionProvider.notifier).onGoogleChanged();
    ref.invalidate(googleEventsProvider);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final connected = ref.watch(connectionStateProvider).google;
    final statusColor =
        connected ? const Color(0xFF2E7D32) : theme.colorScheme.outline;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: statusColor.withValues(alpha: 0.15),
              child: Icon(
                connected ? Icons.check_circle : Icons.event_outlined,
                color: statusColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Googleカレンダー',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        connected ? '連携済み' : '未連携',
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: statusColor),
                      ),
                    ],
                  ),
                  Text(
                    '自分の予定を授業カレンダーに統合',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.all(8),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (connected)
              TextButton(onPressed: _disconnect, child: const Text('解除'))
            else
              FilledButton.tonal(
                onPressed: _connect,
                child: const Text('連携'),
              ),
          ],
        ),
      ),
    );
  }
}
