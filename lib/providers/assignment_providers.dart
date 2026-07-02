import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils.dart';
import '../models/assignment.dart';
import '../services/mock_data.dart';

class AssignmentsNotifier extends Notifier<List<Assignment>> {
  @override
  List<Assignment> build() => MockData.assignments();

  void updateStatus(String id, AssignmentStatus status) {
    state = [
      for (final a in state) a.id == id ? a.copyWith(status: status) : a,
    ];
  }

  /// 未着手 → 進行中 → 完了 → 未着手 と循環
  void cycleStatus(String id) {
    state = [
      for (final a in state) a.id == id ? a.copyWith(status: a.status.next) : a,
    ];
  }
}

final assignmentsProvider =
    NotifierProvider<AssignmentsNotifier, List<Assignment>>(
        AssignmentsNotifier.new);

/// 課題画面の表示モード
enum AssignmentView { list, calendar }

final assignmentViewProvider =
    StateProvider<AssignmentView>((ref) => AssignmentView.list);

/// カレンダーの日付タップで設定される絞り込み日（null = 全件）
final assignmentDateFilterProvider = StateProvider<DateTime?>((ref) => null);

/// 今日が期限の課題
final todayAssignmentsProvider = Provider<List<Assignment>>((ref) {
  final today = dateOnly(DateTime.now());
  final list = ref
      .watch(assignmentsProvider)
      .where((a) => dateOnly(a.dueDate) == today)
      .toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return list;
});

/// 未完了かつ期限が未来の課題（期限が近い順）
final upcomingAssignmentsProvider = Provider<List<Assignment>>((ref) {
  final now = DateTime.now();
  final list = ref
      .watch(assignmentsProvider)
      .where((a) => !a.isDone && a.dueDate.isAfter(now))
      .toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return list;
});

/// CLE添付ファイルを講義名ごとにまとめる（一元管理UI用）
final attachmentsByCourseProvider =
    Provider<Map<String, List<AttachmentFile>>>((ref) {
  final map = <String, List<AttachmentFile>>{};
  for (final a in ref.watch(assignmentsProvider)) {
    if (a.attachments.isEmpty) continue;
    map.putIfAbsent(a.courseName, () => []).addAll(a.attachments);
  }
  return map;
});
