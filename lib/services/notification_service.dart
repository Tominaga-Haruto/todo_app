import 'package:flutter/foundation.dart';

import '../models/assignment.dart';
import '../models/settings.dart';

/// ローカルプッシュ通知サービス（モック実装）。
///
/// 本番では `flutter_local_notifications` を導入し、
/// `zonedSchedule()` で「期限 - オフセット」の時刻に通知を予約する。
/// - Android: build.gradle で coreLibraryDesugaring の有効化が必要
/// - iOS: AppDelegate で通知権限のリクエストが必要
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  /// 未完了の課題すべてに対し、選択された通知タイミングで通知を予約し直す。
  Future<void> rescheduleAll({
    required List<Assignment> assignments,
    required NotificationSettings settings,
  }) async {
    final now = DateTime.now();
    var count = 0;
    for (final a in assignments.where((a) => !a.isDone)) {
      for (final option in settings.reminders) {
        final fireAt = a.dueDate.subtract(option.offset);
        if (fireAt.isAfter(now)) {
          count++;
          debugPrint('[通知予約(モック)] ${a.title} → $fireAt（${option.label}）');
        }
      }
    }
    debugPrint('[通知予約(モック)] 合計 $count 件 / 繰り返し: ${settings.repeat}');
  }
}
