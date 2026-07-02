/// 通知タイミングの選択肢
enum ReminderOption {
  m30('30分前', Duration(minutes: 30)),
  h1('1時間前', Duration(hours: 1)),
  h2('2時間前', Duration(hours: 2)),
  h6('6時間前', Duration(hours: 6)),
  h12('12時間前', Duration(hours: 12)),
  d1('1日前', Duration(days: 1)),
  d2('2日前', Duration(days: 2)),
  d3('3日前', Duration(days: 3));

  const ReminderOption(this.label, this.offset);
  final String label;
  final Duration offset;
}

/// 通知設定
class NotificationSettings {
  const NotificationSettings({
    this.reminders = const {ReminderOption.d1, ReminderOption.h1},
    this.repeat = false,
  });

  final Set<ReminderOption> reminders;

  /// 期限までの繰り返し通知
  final bool repeat;

  NotificationSettings copyWith({
    Set<ReminderOption>? reminders,
    bool? repeat,
  }) =>
      NotificationSettings(
        reminders: reminders ?? this.reminders,
        repeat: repeat ?? this.repeat,
      );
}

/// KOAN / CLE / Googleカレンダーの連携設定
class LinkSettings {
  const LinkSettings({
    this.koanUrl = '',
    this.cleUrl = '',
    this.koanConnected = false,
    this.cleConnected = false,
    this.googleLinked = false,
  });

  final String koanUrl;
  final String cleUrl;
  final bool koanConnected;
  final bool cleConnected;
  final bool googleLinked;

  LinkSettings copyWith({
    String? koanUrl,
    String? cleUrl,
    bool? koanConnected,
    bool? cleConnected,
    bool? googleLinked,
  }) =>
      LinkSettings(
        koanUrl: koanUrl ?? this.koanUrl,
        cleUrl: cleUrl ?? this.cleUrl,
        koanConnected: koanConnected ?? this.koanConnected,
        cleConnected: cleConnected ?? this.cleConnected,
        googleLinked: googleLinked ?? this.googleLinked,
      );
}
