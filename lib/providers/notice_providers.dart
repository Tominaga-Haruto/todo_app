import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notice.dart';
import 'service_providers.dart';
import 'session_providers.dart';
import 'settings_providers.dart';

/// AI振り分けの実行中フラグ
final aiClassifyingProvider = StateProvider<bool>((ref) => false);

/// 掲示のユーザー状態（既読/ブックマーク/重要）をローカル永続化するNotifier。
/// スクレイピングで取得した本文リストと id で突き合わせて合成する。
class NoticeFlagsNotifier extends Notifier<Map<String, NoticeFlags>> {
  static const _key = 'notice_flags';

  @override
  Map<String, NoticeFlags> build() {
    final stored = ref.read(sharedPreferencesProvider).getString(_key);
    if (stored == null) return {};
    try {
      return (jsonDecode(stored) as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, NoticeFlags.fromJson(v as Map<String, dynamic>)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _persist() async {
    await ref.read(sharedPreferencesProvider).setString(
          _key,
          jsonEncode(state.map((k, v) => MapEntry(k, v.toJson()))),
        );
  }

  NoticeFlags _of(String id) => state[id] ?? const NoticeFlags();

  Future<void> toggleRead(String id) async {
    final f = _of(id);
    state = {...state, id: f.copyWith(isRead: !f.isRead)};
    await _persist();
  }

  Future<void> markRead(String id) async {
    final f = _of(id);
    if (f.isRead) return;
    state = {...state, id: f.copyWith(isRead: true)};
    await _persist();
  }

  Future<void> toggleBookmark(String id) async {
    final f = _of(id);
    state = {...state, id: f.copyWith(isBookmarked: !f.isBookmarked)};
    await _persist();
  }

  Future<void> setImportant(Set<String> importantIds) async {
    final next = <String, NoticeFlags>{...state};
    // 全idについて重要フラグを再設定（AI判定結果で上書き）
    final allIds = {...state.keys, ...importantIds};
    for (final id in allIds) {
      final f = next[id] ?? const NoticeFlags();
      next[id] = f.copyWith(isImportant: importantIds.contains(id));
    }
    state = next;
    await _persist();
  }
}

final noticeFlagsProvider =
    NotifierProvider<NoticeFlagsNotifier, Map<String, NoticeFlags>>(
        NoticeFlagsNotifier.new);

/// KOANをスクレイピングして掲示本文を取得するNotifier
class NoticesNotifier extends AsyncNotifier<List<Notice>> {
  @override
  Future<List<Notice>> build() async {
    final connected = ref.watch(
        connectionProvider.select((s) => s.valueOrNull?.koan ?? false));
    if (!connected) return const [];
    final notices = await ref.read(koanScraperProvider).fetchNotices();
    return [...notices]..sort((a, b) => b.postedAt.compareTo(a.postedAt));
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// AI自動振り分け: 条件に合う掲示に重要フラグを付与する。戻り値は件数。
  Future<int> classifyWithAi(String condition) async {
    final notices = state.valueOrNull ?? const [];
    if (notices.isEmpty) return 0;
    ref.read(aiClassifyingProvider.notifier).state = true;
    try {
      final ids = await ref.read(geminiServiceProvider).pickImportantNoticeIds(
            notices: notices,
            condition: condition,
          );
      await ref.read(noticeFlagsProvider.notifier).setImportant(ids);
      return ids.length;
    } finally {
      ref.read(aiClassifyingProvider.notifier).state = false;
    }
  }
}

final noticesProvider =
    AsyncNotifierProvider<NoticesNotifier, List<Notice>>(NoticesNotifier.new);

/// スクレイピング結果 + ローカルフラグを合成した掲示リスト
final mergedNoticesProvider = Provider<List<Notice>>((ref) {
  final notices = ref.watch(noticesProvider).valueOrNull ?? const <Notice>[];
  final flags = ref.watch(noticeFlagsProvider);
  return [
    for (final n in notices)
      () {
        final f = flags[n.id];
        if (f == null) return n;
        return n.copyWith(
          isRead: f.isRead,
          isBookmarked: f.isBookmarked,
          isImportant: f.isImportant,
        );
      }(),
  ];
});

/// カテゴリタブ:
/// - 'important'    = 重要（AI判定 or ブックマーク）を統合表示する専用タブ
/// - NoticeCategory = 該当カテゴリ
final noticeTabProvider =
    StateProvider<Object>((ref) => 'important');

/// キーワード検索
final noticeSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredNoticesProvider = Provider<List<Notice>>((ref) {
  final tab = ref.watch(noticeTabProvider);
  final query = ref.watch(noticeSearchQueryProvider).trim();

  var notices = [...ref.watch(mergedNoticesProvider)]
    ..sort((a, b) => b.postedAt.compareTo(a.postedAt));

  if (tab == 'important') {
    // 重要タブ = AI重要判定 または ブックマークを統合
    notices =
        notices.where((n) => n.isImportant || n.isBookmarked).toList();
  } else if (tab is NoticeCategory) {
    notices = notices.where((n) => n.category == tab).toList();
  }
  if (query.isNotEmpty) {
    notices = notices
        .where((n) => n.title.contains(query) || n.body.contains(query))
        .toList();
  }
  return notices;
});
