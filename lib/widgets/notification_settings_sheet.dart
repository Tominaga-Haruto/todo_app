import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/settings.dart';
import '../providers/settings_providers.dart';

/// ヘッダーの通知ボタンから開く通知設定シート
class NotificationSettingsSheet extends ConsumerStatefulWidget {
  const NotificationSettingsSheet({super.key});

  @override
  ConsumerState<NotificationSettingsSheet> createState() =>
      _NotificationSettingsSheetState();
}

class _NotificationSettingsSheetState
    extends ConsumerState<NotificationSettingsSheet> {
  late Set<ReminderOption> _selected;
  late bool _repeat;

  @override
  void initState() {
    super.initState();
    final s = ref.read(notificationSettingsProvider);
    _selected = {...s.reminders};
    _repeat = s.repeat;
  }

  Future<void> _save() async {
    await ref
        .read(notificationSettingsProvider.notifier)
        .save(reminders: _selected, repeat: _repeat);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('通知設定を保存し、通知を予約しました（モック）')),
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
            '通知設定',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            '課題の期限前に通知するタイミングを選択できます（複数可）',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in ReminderOption.values)
                FilterChip(
                  label: Text(option.label),
                  selected: _selected.contains(option),
                  onSelected: (v) => setState(() {
                    v ? _selected.add(option) : _selected.remove(option);
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('繰り返し通知'),
            subtitle: const Text('期限を過ぎるまで1時間ごとに再通知します'),
            value: _repeat,
            onChanged: (v) => setState(() => _repeat = v),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('保存する'),
            ),
          ),
        ],
      ),
    );
  }
}
