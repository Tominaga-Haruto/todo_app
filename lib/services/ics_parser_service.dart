import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:icalendar_parser/icalendar_parser.dart';

/// iCalendar取得・解析の失敗
class IcsFetchException implements Exception {
  const IcsFetchException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// .icsファイル内の1つのVEVENT
class IcsEvent {
  const IcsEvent({
    required this.uid,
    required this.summary,
    required this.start,
    this.end,
    this.description = '',
    this.location = '',
    this.url = '',
  });

  final String uid;
  final String summary;
  final DateTime start;
  final DateTime? end;
  final String description;
  final String location;
  final String url;
}

/// ユーザーが登録した iCalendar形式(.ics) のURLをダウンロードし、
/// `icalendar_parser` でイベントリストへ変換するサービス。
/// KOAN / CLE のカレンダー共有URLの両方で使用する。
class IcsParserService {
  const IcsParserService();

  /// URLから.icsをダウンロードしてイベント一覧を返す
  Future<List<IcsEvent>> fetchEvents(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return const [];

    final Uri uri;
    try {
      // webcal:// スキームは https:// に読み替える
      uri = Uri.parse(trimmed.replaceFirst(RegExp(r'^webcal://'), 'https://'));
    } catch (_) {
      throw const IcsFetchException('URLの形式が正しくありません');
    }

    final http.Response response;
    try {
      response = await http.get(uri).timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const IcsFetchException('接続がタイムアウトしました（30秒）');
    } catch (e) {
      throw IcsFetchException('カレンダーを取得できませんでした: $e');
    }
    if (response.statusCode != 200) {
      throw IcsFetchException(
        'カレンダーを取得できませんでした (HTTP ${response.statusCode})。'
        'URLの有効期限が切れていないか確認してください。',
      );
    }

    // 日本語の文字化け対策としてUTF-8で明示的にデコード
    return parse(utf8.decode(response.bodyBytes, allowMalformed: true));
  }

  /// .ics文字列をイベント一覧に変換する
  List<IcsEvent> parse(String icsString) {
    final ICalendar calendar;
    try {
      calendar = ICalendar.fromString(icsString);
    } catch (e) {
      throw IcsFetchException('iCalendar形式の解析に失敗しました: $e');
    }

    final events = <IcsEvent>[];
    for (final item in calendar.data) {
      if ((item['type'] ?? '').toString().toUpperCase() != 'VEVENT') continue;

      final start = _toDateTime(item['dtstart']);
      if (start == null) continue;

      final summary = _text(item['summary']);
      events.add(
        IcsEvent(
          uid: _text(item['uid']).isNotEmpty
              ? _text(item['uid'])
              : '$summary-${start.toIso8601String()}',
          summary: summary.isNotEmpty ? summary : '(タイトルなし)',
          start: start,
          end: _toDateTime(item['dtend']),
          description: _text(item['description']),
          location: _text(item['location']),
          url: _text(item['url']),
        ),
      );
    }
    events.sort((a, b) => a.start.compareTo(b.start));
    return events;
  }

  String _text(dynamic value) {
    if (value == null) return '';
    return value
        .toString()
        .replaceAll(r'\n', '\n')
        .replaceAll(r'\,', ',')
        .trim();
  }

  /// icalendar_parser の IcsDateTime / 文字列 / DateTime を吸収してローカル時刻へ
  DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    if (value is IcsDateTime) {
      final dt = value.toDateTime();
      if (dt != null) return dt.toLocal();
      return _parseIcsString(value.dt);
    }
    return _parseIcsString(value.toString());
  }

  DateTime? _parseIcsString(String s) {
    final direct = DateTime.tryParse(s);
    if (direct != null) return direct.toLocal();

    // 20260706T235900Z / 20260706 形式
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})(Z)?)?$')
        .firstMatch(s.trim());
    if (m == null) return null;
    final year = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    final day = int.parse(m.group(3)!);
    final hour = int.tryParse(m.group(4) ?? '') ?? 0;
    final minute = int.tryParse(m.group(5) ?? '') ?? 0;
    final second = int.tryParse(m.group(6) ?? '') ?? 0;
    if (m.group(7) == 'Z') {
      return DateTime.utc(year, month, day, hour, minute, second).toLocal();
    }
    return DateTime(year, month, day, hour, minute, second);
  }
}
