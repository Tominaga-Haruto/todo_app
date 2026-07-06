import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:googleapis_auth/auth_io.dart';

import '../models/lecture.dart';

class GoogleCalendarException implements Exception {
  const GoogleCalendarException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Google Calendar API から予定を取得するサービス。
///
/// 認証はプロジェクトルートに配置済みの `credentials.json`
/// （サービスアカウントのJSONキー）を使用する。
/// 取得対象のカレンダーIDは .env の GOOGLE_CALENDAR_ID で指定し、
/// そのカレンダーをサービスアカウントのメールアドレスに共有しておく必要がある。
class GoogleCalendarService {
  const GoogleCalendarService();

  static const _credentialsAsset = 'credentials.json';

  Future<List<GoogleCalendarEvent>> fetchEvents() async {
    // ルートの credentials.json を読み込む（pubspecでアセット宣言済み）
    final String raw;
    try {
      raw = await rootBundle.loadString(_credentialsAsset);
    } catch (_) {
      throw const GoogleCalendarException(
        'credentials.json を読み込めませんでした。プロジェクト直下に配置されているか確認してください。',
      );
    }

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      throw const GoogleCalendarException(
        'credentials.json がJSONとして解析できませんでした。',
      );
    }
    if (!json.containsKey('client_email') || !json.containsKey('private_key')) {
      throw const GoogleCalendarException(
        'credentials.json にサービスアカウントのキー(client_email / private_key)が含まれていません。',
      );
    }

    final calendarId = (dotenv.env['GOOGLE_CALENDAR_ID'] ?? '').trim();
    if (calendarId.isEmpty) {
      throw const GoogleCalendarException(
        '.env に GOOGLE_CALENDAR_ID（通常は自分のGmailアドレス）を設定してください。',
      );
    }

    final credentials = ServiceAccountCredentials.fromJson(json);
    final client = await clientViaServiceAccount(
      credentials,
      [gcal.CalendarApi.calendarReadonlyScope],
    );
    try {
      final now = DateTime.now();
      final result = await gcal.CalendarApi(client).events.list(
            calendarId,
            timeMin: now.subtract(const Duration(days: 30)).toUtc(),
            timeMax: now.add(const Duration(days: 60)).toUtc(),
            singleEvents: true,
            orderBy: 'startTime',
            maxResults: 250,
          );

      final events = <GoogleCalendarEvent>[];
      for (final e in result.items ?? const <gcal.Event>[]) {
        final startDateTime = e.start?.dateTime?.toLocal();
        final startDate = e.start?.date;
        final start = startDateTime ?? startDate;
        if (start == null) continue;
        events.add(
          GoogleCalendarEvent(
            id: e.id ?? '${e.summary}-$start',
            title: e.summary ?? '(無題の予定)',
            start: start,
            end: e.end?.dateTime?.toLocal() ?? e.end?.date,
            isAllDay: startDateTime == null,
          ),
        );
      }
      return events;
    } on GoogleCalendarException {
      rethrow;
    } catch (e) {
      throw GoogleCalendarException(
        'Googleカレンダーの取得に失敗しました: $e\n'
        '対象カレンダーがサービスアカウントに共有されているか確認してください。',
      );
    } finally {
      client.close();
    }
  }
}
