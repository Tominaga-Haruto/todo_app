import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils.dart';
import '../models/assignment.dart';
import '../models/settings.dart';

/// flutter_local_notifications による課題リマインダー通知サービス。
/// iOS / Android / Windows 対応。掲示の再通知機能は廃止済み。
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// iOSの保留通知上限(64件)を考慮した予約上限
  static const _maxScheduled = 60;

  Future<void> init() async {
    if (_initialized) return;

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

  int _idFor(String key) => key.hashCode & 0x7fffffff;

  /// 未完了課題すべてのリマインド通知を予約し直す。
  Future<void> rescheduleAssignmentReminders({
    required List<Assignment> assignments,
    required NotificationSettings settings,
  }) async {
    await init();
    await _plugin.cancelAll();

    if (settings.reminders.isEmpty) return;
    final now = DateTime.now();
    var scheduledCount = 0;

    final pending = assignments.where((a) => !a.isDone).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    for (final a in pending) {
      final times = <DateTime>{
        for (final offset in settings.reminders) a.dueDate.subtract(offset),
      };

      if (settings.repeat) {
        final earliestOffset =
            settings.reminders.reduce((x, y) => x > y ? x : y);
        var t =
            a.dueDate.subtract(earliestOffset).add(settings.repeatInterval);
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
}
