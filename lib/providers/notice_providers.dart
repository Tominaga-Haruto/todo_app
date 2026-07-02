import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notice.dart';
import '../services/gemini_service.dart';
import '../services/mock_data.dart';

final geminiServiceProvider = Provider<GeminiService>((ref) => GeminiService());

/// AI振り分けの実行中フラグ
final aiClassifyingProvider = StateProvider<bool>((ref) => false);

class NoticesNotifier extends Notifier<List<Notice>> {
  @override
  List<Notice> build() => MockData.notices();

  void markRead(String id) {
    state = [
      for (final n in state) n.id == id ? n.copyWith(isRead: true) : n,
    ];
  }

  /// Gemini API（モック）でユーザー条件に合う掲示に「重要」バッジを付与する。
  /// 戻り値は重要判定された件数。
  Future<int> classifyWithAi(String condition) async {
    ref.read(aiClassifyingProvider.notifier).state = true;
    try {
      final ids = await ref.read(geminiServiceProvider).pickImportantNoticeIds(
            notices: state,
            condition: condition,
          );
      state = [
        for (final n in state) n.copyWith(isImportant: ids.contains(n.id)),
      ];
      return ids.length;
    } finally {
      ref.read(aiClassifyingProvider.notifier).state = false;
    }
  }
}

final noticesProvider =
    NotifierProvider<NoticesNotifier, List<Notice>>(NoticesNotifier.new);

/// 絞り込み条件:
/// - null          = すべて
/// - 'important'   = 重要バッジのみ
/// - NoticeCategory = 該当カテゴリのみ
final noticeFilterProvider = StateProvider<Object?>((ref) => null);

final filteredNoticesProvider = Provider<List<Notice>>((ref) {
  final filter = ref.watch(noticeFilterProvider);
  final notices = [...ref.watch(noticesProvider)]
    ..sort((a, b) => b.postedAt.compareTo(a.postedAt));
  if (filter == null) return notices;
  if (filter == 'important') {
    return notices.where((n) => n.isImportant).toList();
  }
  return notices.where((n) => n.category == filter).toList();
});
