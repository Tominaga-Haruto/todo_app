/// 通知タイミングのプリセット（UIの「プリセットから追加」に使用）
const List<Duration> reminderPresets = [
  Duration(minutes: 30),
  Duration(hours: 1),
  Duration(hours: 2),
  Duration(hours: 6),
  Duration(hours: 12),
  Duration(days: 1),
  Duration(days: 2),
  Duration(days: 3),
];

/// 課題リマインダーの通知設定（任意の間隔をカスタマイズ可能）
class NotificationSettings {
  const NotificationSettings({
    this.reminders = const [Duration(days: 1), Duration(hours: 1)],
    this.repeat = false,
    this.repeatInterval = const Duration(hours: 1),
  });

  /// 期限の何時間前に通知するか（複数・カスタム値可）
  final List<Duration> reminders;

  /// 期限まで繰り返し再通知するか
  final bool repeat;

  /// 繰り返しの間隔（カスタム可）
  final Duration repeatInterval;

  NotificationSettings copyWith({
    List<Duration>? reminders,
    bool? repeat,
    Duration? repeatInterval,
  }) =>
      NotificationSettings(
        reminders: reminders ?? this.reminders,
        repeat: repeat ?? this.repeat,
        repeatInterval: repeatInterval ?? this.repeatInterval,
      );

  Map<String, dynamic> toJson() => {
        'reminderMinutes': [for (final d in reminders) d.inMinutes],
        'repeat': repeat,
        'repeatIntervalMinutes': repeatInterval.inMinutes,
      };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) =>
      NotificationSettings(
        reminders: [
          for (final m in (json['reminderMinutes'] as List? ?? const []))
            Duration(minutes: (m as num).toInt()),
        ],
        repeat: json['repeat'] as bool? ?? false,
        repeatInterval: Duration(
          minutes: (json['repeatIntervalMinutes'] as num? ?? 60).toInt(),
        ),
      );
}
