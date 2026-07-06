import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils.dart';
import '../models/settings.dart';
import '../providers/settings_providers.dart';

/// カスタム間隔の単位
enum _TimeUnit {
  minutes('分', Duration(minutes: 1)),
  hours('時間', Duration(hours: 1)),
  days('日', Duration(days: 1));

  const _TimeUnit(this.label, this.unit);
  final String label;
  final Duration unit;
}

/// ヘッダーの通知ボタンから開く通知設定シート。
/// プリセットに加え、任意の間隔・繰り返し間隔をカスタマイズできる。
class NotificationSettingsSheet extends ConsumerStatefulWidget {
  const NotificationSettingsSheet({super.key});

  @override
  ConsumerState<NotificationSettingsSheet> createState() =>
      _NotificationSettingsSheetState();
}

class _NotificationSettingsSheetState
    extends ConsumerState<NotificationSettingsSheet> {
  late List<Duration> _reminders;
  late bool _repeat;
  late Duration _repeatInterval;

  final _customValueController = TextEditingController();
  _TimeUnit _customUnit = _TimeUnit.hours;

  final _repeatValueController = TextEditingController();
  _TimeUnit _repeatUnit = _TimeUnit.hours;

  @override
  void initState() {
    super.initState();
    final s = ref.read(notificationSettingsProvider);
    _reminders = [...s.reminders]..sort();
    _repeat = s.repeat;
    _repeatInterval = s.repeatInterval;
    _initRepeatFields();
  }

  void _initRepeatFields() {
    if (_repeatInterval.inMinutes % Duration.minutesPerDay == 0) {
      _repeatUnit = _TimeUnit.days;
      _repeatValueController.text = '${_repeatInterval.inDays}';
    } else if (_repeatInterval.inMinutes % Duration.minutesPerHour == 0) {
      _repeatUnit = _TimeUnit.hours;
      _repeatValueController.text = '${_repeatInterval.inHours}';
    } else {
      _repeatUnit = _TimeUnit.minutes;
      _repeatValueController.text = '${_repeatInterval.inMinutes}';
    }
  }

  @override
  void dispose() {
    _customValueController.dispose();
    _repeatValueController.dispose();
    super.dispose();
  }

  void _addCustomReminder() {
    final value = int.tryParse(_customValueController.text.trim());
    if (value == null || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('1以上の数値を入力してください')),
      );
      return;
    }
    final duration = _customUnit.unit * value;
    if (_reminders.contains(duration)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${reminderLabel(duration)} は追加済みです')),
      );
      return;
    }
    setState(() {
      _reminders = [..._reminders, duration]..sort();
      _customValueController.clear();
    });
  }

  Future<void> _save() async {
    var repeatInterval = _repeatInterval;
    if (_repeat) {
      final value = int.tryParse(_repeatValueController.text.trim());
      if (value == null || value <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('繰り返し間隔に1以上の数値を入力してください')),
        );
        return;
      }
      repeatInterval = _repeatUnit.unit * value;
    }

    await ref.read(notificationSettingsProvider.notifier).save(
          NotificationSettings(
            reminders: _reminders,
            repeat: _repeat,
            repeatInterval: repeatInterval,
          ),
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('通知設定を保存し、リマインドを予約し直しました')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subColor = theme.colorScheme.onSurfaceVariant;
    final unselectedPresets =
        reminderPresets.where((p) => !_reminders.contains(p)).toList();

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
              '通知設定',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '課題の期限前に通知するタイミング（複数・カスタム可）',
              style: theme.textTheme.bodySmall?.copyWith(color: subColor),
            ),
            const SizedBox(height: 12),

            // ------------------------------------ 設定中のタイミング
            if (_reminders.isEmpty)
              Text(
                '通知タイミングが設定されていません',
                style: theme.textTheme.bodyMedium?.copyWith(color: subColor),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in _reminders)
                    InputChip(
                      label: Text(reminderLabel(d)),
                      onDeleted: () =>
                          setState(() => _reminders.remove(d)),
                    ),
                ],
              ),
            const SizedBox(height: 16),

            // ------------------------------------ プリセットから追加
            if (unselectedPresets.isNotEmpty) ...[
              Text(
                'プリセットから追加',
                style: theme.textTheme.labelMedium?.copyWith(color: subColor),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in unselectedPresets)
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: Text(reminderLabel(p)),
                      onPressed: () =>
                          setState(() => _reminders = [..._reminders, p]..sort()),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // ------------------------------------ カスタム追加
            Text(
              'カスタム間隔を追加',
              style: theme.textTheme.labelMedium?.copyWith(color: subColor),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                SizedBox(
                  width: 90,
                  child: TextField(
                    controller: _customValueController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: '例: 45',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<_TimeUnit>(
                  value: _customUnit,
                  items: [
                    for (final u in _TimeUnit.values)
                      DropdownMenuItem(value: u, child: Text('${u.label}前')),
                  ],
                  onChanged: (u) =>
                      setState(() => _customUnit = u ?? _TimeUnit.hours),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: _addCustomReminder,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('追加'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // ------------------------------------ 繰り返し
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('繰り返し通知'),
              subtitle: const Text('最初のリマインドから期限まで、指定間隔で再通知します'),
              value: _repeat,
              onChanged: (v) => setState(() => _repeat = v),
            ),
            if (_repeat)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Text(
                      '繰り返し間隔: ',
                      style: theme.textTheme.bodyMedium,
                    ),
                    SizedBox(
                      width: 70,
                      child: TextField(
                        controller: _repeatValueController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<_TimeUnit>(
                      value: _repeatUnit,
                      items: [
                        for (final u in _TimeUnit.values)
                          DropdownMenuItem(
                              value: u, child: Text('${u.label}ごと')),
                      ],
                      onChanged: (u) =>
                          setState(() => _repeatUnit = u ?? _TimeUnit.hours),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('保存して通知を予約'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
