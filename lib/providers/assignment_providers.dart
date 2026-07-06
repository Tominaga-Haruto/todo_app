import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils.dart';
import '../models/assignment.dart';
import '../services/notification_service.dart';
import 'service_providers.dart';
import 'settings_providers.dart';

/// CLEのiCalendarフィードから課題を取得するNotifier。
/// ステータスの変更はローカル(SharedPreferences)に保存され、再取得後も維持される。
class AssignmentsNotifier extends AsyncNotifier<List<Assignment>> {
  static const _overridesKey = 'assignment_status_overrides';

  @override
  Future<List<Assignment>> build() async {
    // URLが変更されたら自動で再取得される
    final cleUrl = ref.watch(linkSettingsProvider.select((s) => s.cleUrl));
    if (cleUrl.trim().isEmpty) return const [];

    final events = await ref.read(icsServiceProvider).fetchEvents(cleUrl);
    final overrides = _loadOverrides();

    final assignments = <Assignment>[];
    for (final e in events) {
      final due = e.end ?? e.start;
      final (course, title) = _splitCourse(e.summary);
      var assignment = Assignment(
        id: e.uid,
        title: title,
        courseName: course,
        dueDate: due,
        description: e.description,
        url: e.url,
        source: 'CLE',
      );
      final statusIndex = overrides[assignment.id];
      if (statusIndex != null &&
          statusIndex >= 0 &&
          statusIndex < AssignmentStatus.values.length) {
        assignment = assignment.copyWith(
          status: AssignmentStatus.values[statusIndex],
        );
      }
      assignments.add(assignment);
    }
    assignments.sort((a, b) => a.dueDate.compareTo(b.dueDate));

    // 取得のたびにリマインド通知を予約し直す
    await NotificationService.instance.rescheduleAssignmentReminders(
      assignments: assignments,
      settings: ref.read(notificationSettingsProvider),
    );
    return assignments;
  }

  /// CLEのSUMMARYから講義名を推定する。「[講義名] 課題名」形式に対応。
  (String, String) _splitCourse(String summary) {
    final match = RegExp(r'^\[(.+?)\]\s*(.+)$').firstMatch(summary);
    if (match != null) return (match.group(1)!, match.group(2)!);
    return ('CLE', summary);
  }

  Map<String, int> _loadOverrides() {
    final stored =
        ref.read(sharedPreferencesProvider).getString(_overridesKey);
    if (stored == null) return {};
    try {
      return (jsonDecode(stored) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveOverride(String id, AssignmentStatus status) async {
    final overrides = _loadOverrides()..[id] = status.index;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_overridesKey, jsonEncode(overrides));
  }

  Future<void> updateStatus(String id, AssignmentStatus status) async {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData([
      for (final a in current) a.id == id ? a.copyWith(status: status) : a,
    ]);
    await _saveOverride(id, status);
  }

  /// 未着手 → 進行中 → 完了 → 未着手 と循環
  Future<void> cycleStatus(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final target = current.where((a) => a.id == id).firstOrNull;
    if (target == null) return;
    await updateStatus(id, target.status.next);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final assignmentsProvider =
    AsyncNotifierProvider<AssignmentsNotifier, List<Assignment>>(
        AssignmentsNotifier.new);

/// 課題画面の表示モード
enum AssignmentView { list, calendar }

final assignmentViewProvider =
    StateProvider<AssignmentView>((ref) => AssignmentView.list);

/// カレンダーの日付タップで設定される絞り込み日（null = 全件）
final assignmentDateFilterProvider = StateProvider<DateTime?>((ref) => null);

/// 今日が期限の課題
final todayAssignmentsProvider = Provider<List<Assignment>>((ref) {
  final all = ref.watch(assignmentsProvider).valueOrNull ?? const [];
  final today = dateOnly(DateTime.now());
  return all.where((a) => dateOnly(a.dueDate) == today).toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
});

/// 未完了かつ期限が未来の課題（期限が近い順）
final upcomingAssignmentsProvider = Provider<List<Assignment>>((ref) {
  final all = ref.watch(assignmentsProvider).valueOrNull ?? const [];
  final now = DateTime.now();
  return all.where((a) => !a.isDone && a.dueDate.isAfter(now)).toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
});

/// CLE添付ファイルを講義名ごとにまとめる（iCalendarに添付情報がないため通常は空）
final attachmentsByCourseProvider =
    Provider<Map<String, List<AttachmentFile>>>((ref) {
  final map = <String, List<AttachmentFile>>{};
  for (final a
      in ref.watch(assignmentsProvider).valueOrNull ?? const <Assignment>[]) {
    if (a.attachments.isEmpty) continue;
    map.putIfAbsent(a.courseName, () => []).addAll(a.attachments);
  }
  return map;
});
