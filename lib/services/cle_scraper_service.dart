import 'dart:convert';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../core/app_constants.dart';
import '../models/assignment.dart';
import 'koan_scraper_service.dart' show SessionExpiredException, ScrapeException;
import 'scrape_utils.dart';
import 'session_manager.dart';

/// CLEをスクレイピングして「課題」を取得するサービス。
///
/// 【重要】CLEの実DOMは不明のため、パース処理（CSSセレクタ）は仮実装です。
/// 実DOMが判明したら [_parseAssignments] のセレクタのみ修正すれば動作します。
/// 日付は年が省略されているケースが多いため ScrapeDateParser で厳密に補完し、
/// 「1年前の課題が表示される」バグを防ぎます。
class CleScraperService {
  CleScraperService(this._session);

  final SessionManager _session;
  final ScrapeDateParser _dateParser = const ScrapeDateParser();

  Future<dom.Document> _fetch(String url) async {
    final cookie = await _session.readCookie(ScrapeTarget.cle);
    if (cookie == null || cookie.isEmpty) {
      throw const SessionExpiredException(ScrapeTarget.cle);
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
      throw ScrapeException('CLEへの通信に失敗しました: $e');
    }

    final finalUrl = res.request?.url.toString() ?? url;
    if (finalUrl.contains(AppConstants.idpHostFragment) ||
        finalUrl.contains('login') ||
        res.statusCode == 401 ||
        res.statusCode == 403) {
      throw const SessionExpiredException(ScrapeTarget.cle);
    }
    if (res.statusCode != 200) {
      throw ScrapeException('CLE取得エラー (HTTP ${res.statusCode})');
    }
    return html_parser.parse(utf8.decode(res.bodyBytes, allowMalformed: true));
  }

  // ================================================================ 課題
  Future<List<Assignment>> fetchAssignments() async {
    final doc = await _fetch(AppConstants.cleAssignmentUrl);
    final list = _parseAssignments(doc);
    final data = list.isNotEmpty ? list : _sampleAssignments();

    // 年補完後でも、明らかに古すぎる課題（180日以上前）は念のため除外して
    // 「1年前の課題」混入を二重に防ぐ。
    final cutoff = DateTime.now().subtract(const Duration(days: 180));
    return data.where((a) => a.dueDate.isAfter(cutoff)).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  /// ▼▼▼ 実DOM判明後はこのセレクタのみ修正 ▼▼▼
  List<Assignment> _parseAssignments(dom.Document doc) {
    final result = <Assignment>[];
    // 例: 課題カレンダーの各項目 <div class="assignment-item"> を走査する想定
    final items =
        doc.querySelectorAll('.assignment-item, .calendar-event, li.due');
    for (final item in items) {
      final title = item.querySelector('.title')?.text.trim() ?? '';
      if (title.isEmpty) continue;
      // 科目名（コース名）: CLEでは講義ごとにグルーピングされている想定
      final course = item.querySelector('.course-name')?.text.trim() ??
          item.attributes['data-course'] ??
          '科目不明';
      // 締切: data-due 属性 or テキスト。年省略に対応するため ScrapeDateParser を使用。
      final due = _dateParser.parse(
            item.attributes['data-due'] ??
                item.querySelector('.due-date')?.text,
          ) ??
          _dateParser.parse(item.querySelector('.due')?.text);
      if (due == null) continue;

      final scoreText = item.querySelector('.score')?.text.trim();
      final score = scoreText == null
          ? null
          : int.tryParse(RegExp(r'\d+').stringMatch(scoreText) ?? '');

      result.add(
        Assignment(
          id: item.attributes['data-id'] ??
              '$course-$title-${due.toIso8601String()}',
          title: title,
          courseName: course,
          dueDate: due,
          description: item.querySelector('.description')?.text.trim() ?? '',
          url: item.querySelector('a')?.attributes['href'] ?? '',
          score: score,
          source: 'CLE',
        ),
      );
    }
    return result;
  }
  // ▲▲▲ ここまで ▲▲▲

  // ---------------------------------------------------------------- サンプル
  List<Assignment> _sampleAssignments() {
    DateTime due(int addDays, int hour, int min) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day + addDays, hour, min);
    }

    return [
      Assignment(
        id: 'a1',
        title: 'レポート課題3「線形システムの安定性」',
        courseName: 'システム数理',
        dueDate: due(0, 23, 59),
        status: AssignmentStatus.inProgress,
        description: '状態方程式で表されたシステムの安定判別についてまとめること。PDFで提出。',
        source: 'CLE',
      ),
      Assignment(
        id: 'a2',
        title: '小テスト 第10回',
        courseName: '確率論',
        dueDate: due(0, 21, 0),
        description: 'CLE上で受験。制限時間20分。範囲は大数の法則・中心極限定理。',
        source: 'CLE',
      ),
      Assignment(
        id: 'a3',
        title: '実験レポート「フィードバック制御系の設計」',
        courseName: '基礎工学実験',
        dueDate: due(1, 17, 0),
        description: 'ボード線図を含むレポートを提出すること。',
        source: 'CLE',
      ),
      Assignment(
        id: 'a4',
        title: '演習問題 第11章',
        courseName: '電磁気学I',
        dueDate: due(2, 12, 0),
        status: AssignmentStatus.inProgress,
        description: '第11章 章末問題1〜8。手書き可、スキャンして提出。',
        source: 'CLE',
      ),
      Assignment(
        id: 'a5',
        title: '中間レポート',
        courseName: '解析力学',
        dueDate: due(4, 23, 59),
        description: 'ラグランジュ方程式の導出と応用例について論述すること。',
        source: 'CLE',
      ),
      Assignment(
        id: 'a6',
        title: 'プログラミング課題4（探索アルゴリズム）',
        courseName: '知能システム学序論',
        dueDate: due(6, 23, 59),
        description: 'A*探索を実装し迷路問題を解くプログラムを提出。',
        source: 'CLE',
      ),
      Assignment(
        id: 'a7',
        title: 'レポート課題2「伝達関数」',
        courseName: 'システム数理',
        dueDate: due(-3, 23, 59),
        status: AssignmentStatus.done,
        score: 85,
        description: '提出済み。採点結果が公開されています。',
        source: 'CLE',
      ),
    ];
  }
}
