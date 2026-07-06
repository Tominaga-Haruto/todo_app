import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notice.dart';
import '../services/notification_service.dart';
import 'service_providers.dart';
import 'settings_providers.dart';

/// AI振り分けの実行中フラグ
final aiClassifyingProvider = StateProvider<bool>((ref) => false);

/// KOANの掲示。
/// KOANの掲示には公開API/iCalendarフィードが存在しないため、
/// ローカル(SharedPreferences)で永続管理する。初回はサンプルデータを投入。
/// 既読・ブックマーク・重要バッジはすべて永続化される。
class NoticesNotifier extends Notifier<List<Notice>> {
  static const _key = 'notices_v2';

  @override
  List<Notice> build() {
    final stored = ref.read(sharedPreferencesProvider).getString(_key);
    if (stored != null) {
      try {
        final list = (jsonDecode(stored) as List)
            .map((e) => Notice.fromJson(e as Map<String, dynamic>))
            .toList();
        return list;
      } catch (_) {
        // 壊れていたら初期データで作り直す
      }
    }
    final seed = _seedNotices();
    _persist(seed);
    return seed;
  }

  Future<void> _persist(List<Notice> notices) async {
    await ref.read(sharedPreferencesProvider).setString(
          _key,
          jsonEncode([for (final n in notices) n.toJson()]),
        );
  }

  Future<void> toggleRead(String id) async {
    state = [
      for (final n in state)
        n.id == id ? n.copyWith(isRead: !n.isRead) : n,
    ];
    await _persist(state);
  }

  Future<void> markRead(String id) async {
    state = [
      for (final n in state) n.id == id ? n.copyWith(isRead: true) : n,
    ];
    await _persist(state);
  }

  Future<void> toggleBookmark(String id) async {
    state = [
      for (final n in state)
        n.id == id ? n.copyWith(isBookmarked: !n.isBookmarked) : n,
    ];
    await _persist(state);
  }

  /// Gemini APIでユーザー条件に合う掲示に「重要」バッジを付与する。
  /// 戻り値は重要判定された件数。通知設定が有効なら新たに重要になった掲示を通知する。
  Future<int> classifyWithAi(String condition) async {
    ref.read(aiClassifyingProvider.notifier).state = true;
    try {
      final ids = await ref.read(geminiServiceProvider).pickImportantNoticeIds(
            notices: state,
            condition: condition,
          );
      final newlyImportantIds = {
        for (final n in state)
          if (!n.isImportant && ids.contains(n.id)) n.id,
      };
      state = [
        for (final n in state) n.copyWith(isImportant: ids.contains(n.id)),
      ];
      await _persist(state);

      // 掲示のプッシュ通知（設定が有効な場合のみ）
      final settings = ref.read(noticeNotificationSettingsProvider);
      if (settings.enabled) {
        for (final n
            in state.where((n) => newlyImportantIds.contains(n.id))) {
          await NotificationService.instance.showNoticeNow(n);
        }
      }
      return ids.length;
    } finally {
      ref.read(aiClassifyingProvider.notifier).state = false;
    }
  }

  /// 初回起動時のサンプル掲示（KOAN掲示は公開APIがないためローカル管理）
  List<Notice> _seedNotices() {
    DateTime at(int addDays, int hour) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day + addDays, hour);
    }

    return [
      Notice(
        id: 'n1',
        title: '【休講】振動・波動論（金曜2限）休講のお知らせ',
        body: '担当教員の学会出張のため、今週金曜の振動・波動論は休講とします。'
            '補講は後日実施予定です。日程が確定し次第、改めて掲示します。',
        category: NoticeCategory.cancellation,
        postedAt: at(0, 8),
      ),
      Notice(
        id: 'n2',
        title: '【教室変更】知能システム学序論（木曜4限） C401 → B301',
        body: '受講者数の増加に伴い、次回以降の知能システム学序論の教室を'
            '基礎工C棟C401から基礎工B棟B301に変更します。間違えないよう注意してください。',
        category: NoticeCategory.roomChange,
        postedAt: at(-1, 15),
      ),
      Notice(
        id: 'n3',
        title: '【補講】解析力学（木曜2限）補講実施のお知らせ',
        body: '先日休講となった解析力学の補講を実施します。'
            '日時・教室はKOANの授業時間割を確認してください。出席は平常点に含まれます。',
        category: NoticeCategory.supplementary,
        postedAt: at(-1, 10),
      ),
      Notice(
        id: 'n4',
        title: '【連絡】奨学金継続手続きについて（対象者は至急）',
        body: '日本学生支援機構奨学金の継続手続きについて、対象の学生は'
            '基礎工学部学務係まで至急お越しください。締切を過ぎると継続できない場合があります。',
        category: NoticeCategory.contact,
        postedAt: at(0, 9),
      ),
      Notice(
        id: 'n5',
        title: '期末試験時間割の公開について',
        body: '前期期末試験の時間割をKOANで公開しました。'
            '試験教室・持込可否の条件を必ず確認してください。',
        category: NoticeCategory.contact,
        postedAt: at(-2, 12),
      ),
      Notice(
        id: 'n6',
        title: '授業料免除（後期分）申請受付のお知らせ',
        body: '後期分授業料免除の申請受付を開始します。'
            '申請書類はマイハンダイからダウンロードできます。締切厳守。',
        category: NoticeCategory.contact,
        postedAt: at(-3, 9),
      ),
      Notice(
        id: 'n7',
        title: '【休講】基礎工学実験（水曜3限）機器点検のため',
        body: '実験装置の定期点検のため、来週の基礎工学実験は休講とします。'
            '実験レポートの提出期限に変更はありません。',
        category: NoticeCategory.cancellation,
        postedAt: at(-4, 10),
      ),
      Notice(
        id: 'n8',
        title: '図書館 開館時間変更のお知らせ（試験期間）',
        body: '試験期間中、理工学図書館の開館時間を延長します。'
            '詳細は図書館Webサイトを確認してください。',
        category: NoticeCategory.other,
        postedAt: at(-5, 11),
      ),
    ];
  }
}

final noticesProvider =
    NotifierProvider<NoticesNotifier, List<Notice>>(NoticesNotifier.new);

/// カテゴリタブ:
/// - null           = すべて
/// - 'important'    = 重要バッジのみ
/// - NoticeCategory = 該当カテゴリのみ
final noticeTabProvider = StateProvider<Object?>((ref) => null);

/// ブックマークのみ表示
final noticeBookmarkFilterProvider = StateProvider<bool>((ref) => false);

/// キーワード検索
final noticeSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredNoticesProvider = Provider<List<Notice>>((ref) {
  final tab = ref.watch(noticeTabProvider);
  final bookmarkOnly = ref.watch(noticeBookmarkFilterProvider);
  final query = ref.watch(noticeSearchQueryProvider).trim();

  var notices = [...ref.watch(noticesProvider)]
    ..sort((a, b) => b.postedAt.compareTo(a.postedAt));

  if (tab == 'important') {
    notices = notices.where((n) => n.isImportant).toList();
  } else if (tab is NoticeCategory) {
    notices = notices.where((n) => n.category == tab).toList();
  }
  if (bookmarkOnly) {
    notices = notices.where((n) => n.isBookmarked).toList();
  }
  if (query.isNotEmpty) {
    notices = notices
        .where((n) => n.title.contains(query) || n.body.contains(query))
        .toList();
  }
  return notices;
});
