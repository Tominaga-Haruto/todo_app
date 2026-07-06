import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils.dart';
import '../models/assignment.dart';
import '../models/notice.dart';
import '../models/settings.dart';

/// flutter_local_notifications による実際のローカルプッシュ通知サービス。
/// iOS / Android / Windows に対応。
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// iOSのスケジュール上限(64件)を考慮した予約上限
  static const _maxScheduled = 60;

  Future<void> init() async {
    if (_initialized) return;

    // タイムゾーン初期化（阪大生向けアプリのため日本時間固定）
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const windows = WindowsInitializationSettings(
      appName: '阪大タスク',
      appUserModelId: 'com.example.handai_task_app',
      guid: 'a9d3f2c1-7b64-4e8a-9c05-3f1d2e6b8a47',
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: android,
        iOS: darwin,
        macOS: darwin,
        windows: windows,
      ),
    );

    // Android 13+ の通知権限をリクエスト
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  NotificationDetails get _assignmentDetails => const NotificationDetails(
        android: AndroidNotificationDetails(
          'assignment_reminder',
          '課題リマインダー',
          channelDescription: '課題の期限前のリマインド通知',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      );

  NotificationDetails get _noticeDetails => const NotificationDetails(
        android: AndroidNotificationDetails(
          'notice_alert',
          '掲示通知',
          channelDescription: '重要な掲示のお知らせ・再通知',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      );

  /// 文字列キーから32bit正整数の通知IDを生成
  int _idFor(String key) => key.hashCode & 0x7fffffff;

  /// 未完了課題すべてのリマインド通知を予約し直す。
  /// 設定変更時・データ再取得時に呼ばれる。
  Future<void> rescheduleAssignmentReminders({
    required List<Assignment> assignments,
    required NotificationSettings settings,
  }) async {
    await init();
    // 予約済み通知を一旦すべてキャンセルして再登録する
    await _plugin.cancelAll();

    if (settings.reminders.isEmpty) return;
    final now = DateTime.now();
    var scheduledCount = 0;

    final pending = assignments.where((a) => !a.isDone).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    for (final a in pending) {
      // 通常のリマインド時刻
      final times = <DateTime>{
        for (final offset in settings.reminders) a.dueDate.subtract(offset),
      };

      // 繰り返し通知: 最初のリマインドから期限まで repeatInterval ごとに追加
      if (settings.repeat) {
        final earliestOffset =
            settings.reminders.reduce((x, y) => x > y ? x : y);
        var t = a.dueDate.subtract(earliestOffset).add(settings.repeatInterval);
        var guard = 0;
        while (t.isBefore(a.dueDate) && guard < 24) {
          times.add(t);
          t = t.add(settings.repeatInterval);
          guard++;
        }
      }

      final sorted = times.where((t) => t.isAfter(now)).toList()..sort();
      for (final t in sorted) {
        if (scheduledCount >= _maxScheduled) return;
        await _plugin.zonedSchedule(
          _idFor('assignment-${a.id}-${t.millisecondsSinceEpoch}'),
          '課題の締切が近づいています',
          '${a.title}（${a.courseName}）期限: ${dateTimeLabel(a.dueDate)}',
          tz.TZDateTime.from(t, tz.local),
          _assignmentDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: a.id,
        );
        scheduledCount++;
      }
    }
  }

  /// 重要な掲示を即時通知する（AI振り分け後など）
  Future<void> showNoticeNow(Notice notice) async {
    await init();
    await _plugin.show(
      _idFor('notice-now-${notice.id}'),
      '重要な掲示【${notice.category.label}】',
      notice.title,
      _noticeDetails,
      payload: notice.id,
    );
  }

  /// 掲示の再通知（スヌーズ）を指定時刻に予約する
  Future<void> scheduleNoticeReminder({
    required Notice notice,
    required DateTime at,
  }) async {
    await init();
    await _plugin.zonedSchedule(
      _idFor('notice-snooze-${notice.id}-${at.millisecondsSinceEpoch}'),
      '掲示の再通知【${notice.category.label}】',
      notice.title,
      tz.TZDateTime.from(at, tz.local),
      _noticeDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: notice.id,
    );
  }
}
