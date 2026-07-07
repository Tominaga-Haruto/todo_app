import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../core/app_constants.dart';
import '../models/lecture.dart';
import '../models/notice.dart';
import 'scrape_utils.dart';
import 'session_manager.dart';

/// セッション切れ（ログインページにリダイレクトされた）ことを表す
class SessionExpiredException implements Exception {
  const SessionExpiredException(this.target);
  final ScrapeTarget target;

  @override
  String toString() =>
      '${target == ScrapeTarget.koan ? 'KOAN' : 'CLE'} のセッションが切れています。再ログインしてください。';
}

class ScrapeException implements Exception {
  const ScrapeException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// KOANをスクレイピングして「授業（時間割）」と「掲示」を取得するサービス。
///
/// 【重要】KOANの実DOMは不明のため、パース処理（CSSセレクタ）は仮実装です。
/// 実DOMが判明したら [_parseLectures] / [_parseNotices] のセレクタのみ
/// 修正すれば動作します（HTTP取得・年補完・モデル変換の骨格は変更不要）。
class KoanScraperService {
  KoanScraperService(this._session);

  final SessionManager _session;
  final ScrapeDateParser _dateParser = const ScrapeDateParser();

  /// セッションCookie付きでGETし、パース済みDocumentを返す。
  /// ログインページに飛ばされていたら SessionExpiredException。
  Future<dom.Document> _fetch(String url) async {
    final cookie = await _session.readCookie(ScrapeTarget.koan);
    if (cookie == null || cookie.isEmpty) {
      throw const SessionExpiredException(ScrapeTarget.koan);
    }

    final http.Response res;
    try {
      res = await http.get(
        Uri.parse(url),
        headers: {
          'Cookie': cookie,
          'User-Agent':
              'Mozilla/5.0 (compatible; HandaiTaskApp/1.0; Flutter)',
        },
      ).timeout(const Duration(seconds: 30));
    } catch (e) {
      throw ScrapeException('KOANへの通信に失敗しました: $e');
    }

    // 統合認証(idp)へリダイレクト = セッション切れ
    final finalUrl = res.request?.url.toString() ?? url;
    if (finalUrl.contains(AppConstants.idpHostFragment) ||
        res.statusCode == 401 ||
        res.statusCode == 403) {
      throw const SessionExpiredException(ScrapeTarget.koan);
    }
    if (res.statusCode != 200) {
      throw ScrapeException('KOAN取得エラー (HTTP ${res.statusCode})');
    }
    return html_parser.parse(utf8.decode(res.bodyBytes, allowMalformed: true));
  }

  // ================================================================ 授業
  Future<List<Lecture>> fetchLectures() async {
    final doc = await _fetch(AppConstants.koanScheduleUrl);
    final lectures = _parseLectures(doc);
    // 実セレクタ未対応で0件のときは、UI確認用のサンプルを返す（実装完了後は削除可）
    return lectures.isNotEmpty ? lectures : _sampleLectures();
  }

  /// ▼▼▼ 実DOM判明後はこのセレクタのみ修正 ▼▼▼
  List<Lecture> _parseLectures(dom.Document doc) {
    final result = <Lecture>[];
    // 例: 時間割テーブルの各コマ <td class="jugyo"> を走査する想定
    final cells = doc.querySelectorAll('td.jugyo, .lecture-cell');
    for (final cell in cells) {
      final name = cell.querySelector('.lecture-name')?.text.trim() ?? '';
      if (name.isEmpty) continue;
      final room = cell.querySelector('.lecture-room')?.text.trim() ?? '';
      final teacher = cell.querySelector('.lecture-teacher')?.text.trim() ?? '';
      // data-* 属性等から日時が取れる想定（要調整）
      final start = _dateParser.parse(cell.attributes['data-start']);
      final end = _dateParser.parse(cell.attributes['data-end']);
      if (start == null) continue;
      result.add(
        Lecture(
          id: cell.attributes['data-id'] ?? '$name-${start.toIso8601String()}',
          name: name,
          start: start,
          end: end ?? start.add(const Duration(minutes: 90)),
          room: room,
          teacher: teacher,
          syllabusUrl: cell.querySelector('a')?.attributes['href'] ?? '',
        ),
      );
    }
    return result;
  }
  // ▲▲▲ ここまで ▲▲▲

  // ================================================================ 掲示
  Future<List<Notice>> fetchNotices() async {
    final doc = await _fetch(AppConstants.koanNoticeUrl);
    final notices = _parseNotices(doc);
    return notices.isNotEmpty ? notices : _sampleNotices();
  }

  /// ▼▼▼ 実DOM判明後はこのセレクタ・カテゴリ対応のみ修正 ▼▼▼
  List<Notice> _parseNotices(dom.Document doc) {
    final result = <Notice>[];
    // 例: 掲示一覧の各行 <tr class="notice-row"> を走査する想定
    final rows = doc.querySelectorAll('tr.notice-row, .keiji-item');
    for (final row in rows) {
      final title = row.querySelector('.notice-title')?.text.trim() ?? '';
      if (title.isEmpty) continue;
      final body = row.querySelector('.notice-body')?.text.trim() ?? '';
      final categoryText =
          row.querySelector('.notice-category')?.text.trim() ?? '';
      final postedAt =
          _dateParser.parse(row.querySelector('.notice-date')?.text) ??
              DateTime.now();
      result.add(
        Notice(
          id: row.attributes['data-id'] ?? '$title-${postedAt.toIso8601String()}',
          title: title,
          body: body,
          category: NoticeCategoryX.fromKoanLabel(categoryText),
          postedAt: postedAt,
        ),
      );
    }
    return result;
  }
  // ▲▲▲ ここまで ▲▲▲

  // ---------------------------------------------------------------- サンプル
  // 実セレクタ対応が完了するまでのUI確認用データ。日付は常に「今日」基準。
  List<Lecture> _sampleLectures() {
    DateTime at(int addDays, int hour, int min) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day + addDays, hour, min);
    }

    // 今週の月〜金にダミー授業を配置
    final monday = () {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: now.weekday - 1));
    }();

    Lecture lec(String id, String name, int weekdayOffset, int startHour,
            String room, String teacher) =>
        Lecture(
          id: id,
          name: name,
          start: monday
              .add(Duration(days: weekdayOffset, hours: startHour)),
          end: monday
              .add(Duration(days: weekdayOffset, hours: startHour + 1, minutes: 30)),
          room: room,
          teacher: teacher,
          syllabusUrl: AppConstants.koanSyllabusUrl,
        );

    return [
      lec('l1', '線形代数続論', 0, 9, '基礎工A101', '佐藤 教授'),
      lec('l2', '電磁気学I', 0, 13, '基礎工B203', '田中 准教授'),
      lec('l3', '確率論', 1, 10, '基礎工C302', '鈴木 教授'),
      lec('l4', 'システム数理', 2, 9, '基礎工A205', '高橋 教授'),
      lec('l5', '基礎工学実験', 2, 13, '実験棟2F', '伊藤 准教授'),
      lec('l6', '解析力学', 3, 10, '基礎工B105', '渡辺 教授'),
      lec('l7', '振動・波動論', 4, 10, '基礎工A102', '中村 教授'),
      // 今日の授業も必ず1件入るように
      Lecture(
        id: 'l-today',
        name: '知能システム学序論',
        start: at(0, 15, 10),
        end: at(0, 16, 40),
        room: '基礎工C401',
        teacher: '山本 准教授',
        syllabusUrl: AppConstants.koanSyllabusUrl,
      ),
    ];
  }

  List<Notice> _sampleNotices() {
    DateTime at(int addDays, int hour) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day + addDays, hour);
    }

    return [
      Notice(
        id: 'n1',
        title: '【休講】振動・波動論（金曜2限）休講のお知らせ',
        body: '担当教員の学会出張のため、今週金曜の振動・波動論は休講とします。補講日程は後日掲示します。',
        category: NoticeCategory.lecture,
        postedAt: at(0, 8),
      ),
      Notice(
        id: 'n2',
        title: '【教室変更】知能システム学序論 C401→B301',
        body: '受講者数増加のため、次回以降の教室を基礎工C棟C401から基礎工B棟B301に変更します。',
        category: NoticeCategory.lecture,
        postedAt: at(-1, 15),
      ),
      Notice(
        id: 'n3',
        title: '奨学金継続手続きについて（対象者は至急）',
        body: '日本学生支援機構奨学金の継続手続きについて、対象学生は学務係まで至急お越しください。',
        category: NoticeCategory.scholarship,
        postedAt: at(0, 9),
      ),
      Notice(
        id: 'n4',
        title: '期末試験時間割の公開について',
        body: '前期期末試験の時間割を公開しました。試験教室・持込条件を必ず確認してください。',
        category: NoticeCategory.academic,
        postedAt: at(-2, 12),
      ),
      Notice(
        id: 'n5',
        title: '個別連絡: システム数理レポートの再提出について',
        body: '提出物に不備があった学生へ個別に連絡しています。CLEを確認してください。',
        category: NoticeCategory.personal,
        postedAt: at(-1, 10),
      ),
      Notice(
        id: 'n6',
        title: 'キャリア支援: 夏季インターンシップ説明会',
        body: '3年生向けインターン説明会を開催します。1・2年生の参加も歓迎します。',
        category: NoticeCategory.career,
        postedAt: at(-3, 13),
      ),
      Notice(
        id: 'n7',
        title: '海外留学プログラム募集説明会',
        body: '交換留学の募集を開始します。オンライン説明会の参加登録はマイハンダイから。',
        category: NoticeCategory.studyAbroad,
        postedAt: at(-4, 11),
      ),
      Notice(
        id: 'n8',
        title: '副専攻・副プログラムの履修相談会',
        body: 'データ科学副プログラム等の履修相談会を実施します。',
        category: NoticeCategory.subProgram,
        postedAt: at(-5, 14),
      ),
    ];
  }
}
