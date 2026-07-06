import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_constants.dart';
import '../core/utils.dart';
import '../providers/service_providers.dart';
import '../providers/settings_providers.dart';

/// ヘッダーの歯車ボタンから開く KOAN / CLE 連携設定シート。
/// .ics URLの登録と、実際にダウンロード・パースを行う接続テストを提供する。
class LinkSettingsSheet extends ConsumerStatefulWidget {
  const LinkSettingsSheet({super.key});

  @override
  ConsumerState<LinkSettingsSheet> createState() => _LinkSettingsSheetState();
}

class _LinkSettingsSheetState extends ConsumerState<LinkSettingsSheet> {
  late final TextEditingController _koanController;
  late final TextEditingController _cleController;
  bool _testingKoan = false;
  bool _testingCle = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(linkSettingsProvider);
    _koanController = TextEditingController(text: settings.koanUrl);
    _cleController = TextEditingController(text: settings.cleUrl);
  }

  @override
  void dispose() {
    _koanController.dispose();
    _cleController.dispose();
    super.dispose();
  }

  /// 実際に.icsをダウンロード・パースして接続確認する
  Future<void> _test(LinkTarget target) async {
    final controller =
        target == LinkTarget.koan ? _koanController : _cleController;
    final url = controller.text.trim();
    final name = target == LinkTarget.koan ? 'KOAN' : 'CLE';
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name のURLを入力してください')),
      );
      return;
    }

    setState(() {
      if (target == LinkTarget.koan) {
        _testingKoan = true;
      } else {
        _testingCle = true;
      }
    });

    try {
      final events = await ref.read(icsServiceProvider).fetchEvents(url);
      await ref.read(linkSettingsProvider.notifier).setUrl(target, url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name 接続成功: ${events.length}件の予定を取得しました'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name 接続エラー: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          if (target == LinkTarget.koan) {
            _testingKoan = false;
          } else {
            _testingCle = false;
          }
        });
      }
    }
  }

  Future<void> _save() async {
    final notifier = ref.read(linkSettingsProvider.notifier);
    await notifier.setUrl(LinkTarget.koan, _koanController.text.trim());
    await notifier.setUrl(LinkTarget.cle, _cleController.text.trim());
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('連携設定を保存しました。データを再取得します。')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(linkSettingsProvider);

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
              'KOAN / CLE 連携設定',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '各システムのカレンダー共有URL（.ics）を設定してください。'
              '接続テストで実際にダウンロード・解析を行います。',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            _ServiceSection(
              name: 'KOAN',
              controller: _koanController,
              connected: settings.koanConnected,
              testing: _testingKoan,
              hint: 'https://koan.osaka-u.ac.jp/... (.ics)',
              siteUrl: AppConstants.koanUrl,
              onTest: () => _test(LinkTarget.koan),
            ),
            const SizedBox(height: 20),
            _ServiceSection(
              name: 'CLE',
              controller: _cleController,
              connected: settings.cleConnected,
              testing: _testingCle,
              hint: 'https://www.cle.osaka-u.ac.jp/... (.ics)',
              siteUrl: AppConstants.cleUrl,
              onTest: () => _test(LinkTarget.cle),
            ),
            const SizedBox(height: 24),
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
      ),
    );
  }
}

class _ServiceSection extends StatelessWidget {
  const _ServiceSection({
    required this.name,
    required this.controller,
    required this.connected,
    required this.testing,
    required this.hint,
    required this.siteUrl,
    required this.onTest,
  });

  final String name;
  final TextEditingController controller;
  final bool connected;
  final bool testing;
  final String hint;
  final String siteUrl;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = connected ? const Color(0xFF2E7D32) : Colors.grey;

    return Column(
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    connected ? Icons.check_circle : Icons.link_off,
                    size: 14,
                    color: statusColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    connected ? 'URL設定済み' : '未設定',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => openExternalUrl(context, siteUrl),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text('$nameを開く'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            isDense: true,
            labelText: '$name カレンダー共有URL (.ics)',
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: testing ? null : onTest,
            icon: testing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.wifi_tethering, size: 18),
            label: Text(testing ? '接続テスト中...' : '接続テスト'),
          ),
        ),
      ],
    );
  }
}
