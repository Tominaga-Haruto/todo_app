import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils.dart';
import '../models/assignment.dart';
import '../services/notification_service.dart';
import 'service_providers.dart';
import 'session_providers.dart';
import 'settings_providers.dart';

/// CLEをスクレイピングして課題を取得するNotifier。
/// ステータスの変更はローカル(SharedPreferences)に保存され、再取得後も維持される。
class AssignmentsNotifier extends AsyncNotifier<List<Assignment>> {
  static const _overridesKey = 'assignment_status_overrides';

  @override
  Future<List<Assignment>> build() async {
    // CLEに接続されたら自動で再取得される
    final connected =
        ref.watch(connectionProvider.select((s) => s.valueOrNull?.cle ?? false));
    if (!connected) return const [];

    final raw = await ref.read(cleScraperProvider).fetchAssignments();
    final overrides = _loadOverrides();

    final assignments = [
      for (final a in raw)
        if (overrides[a.id] != null &&
            overrides[a.id]! >= 0 &&
            overrides[a.id]! < AssignmentStatus.values.length)
          a.copyWith(status: AssignmentStatus.values[overrides[a.id]!])
        else
          a,
    ]..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    // 取得のたびにリマインド通知を予約し直す
    await NotificationService.instance.rescheduleAssignmentReminders(
      assignments: assignments,
      settings: ref.read(notificationSettingsProvider),
    );
    return assignments;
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
  final all = ref.watch(assignmentsProvider).valueOrNull ?? const <Assignment>[];
  final today = dateOnly(DateTime.now());
  return all.where((a) => dateOnly(a.dueDate) == today).toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
});

/// 未完了かつ期限が未来の課題（期限が近い順）
final upcomingAssignmentsProvider = Provider<List<Assignment>>((ref) {
  final all = ref.watch(assignmentsProvider).valueOrNull ?? const <Assignment>[];
  final now = DateTime.now();
  return all.where((a) => !a.isDone && a.dueDate.isAfter(now)).toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
});
