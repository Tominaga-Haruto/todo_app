import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../models/lecture.dart';

class GoogleCalendarException implements Exception {
  const GoogleCalendarException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Googleカレンダー連携（デスクトップOAuth 2.0）。
///
/// google_sign_in は Windows デスクトップ非対応（MissingPluginException）のため使用しない。
/// 代わりに googleapis_auth の `clientViaUserConsent` を使い、
/// - システムのデフォルトブラウザで同意画面を開き（url_launcher）
/// - ループバックサーバー（localhost）でリダイレクトを受け取り
/// - アクセストークンを取得して Calendar API を呼ぶ
/// という「インストール済みアプリ」標準のフローを実装する。
///
/// OAuthクライアントID/シークレットは .env から読み込む（ハードコードしない）:
///   GOOGLE_OAUTH_CLIENT_ID / GOOGLE_OAUTH_CLIENT_SECRET
/// Google Cloud Console で「デスクトップアプリ」種別のOAuthクライアントを作成すること。
class GoogleCalendarService {
  GoogleCalendarService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;
  static const _credKey = 'google_oauth_credentials';
  static const _scopes = [gcal.CalendarApi.calendarReadonlyScope];

  AutoRefreshingAuthClient? _client;

  ClientId _clientId() {
    final id = (dotenv.env['GOOGLE_OAUTH_CLIENT_ID'] ?? '').trim();
    final secret = (dotenv.env['GOOGLE_OAUTH_CLIENT_SECRET'] ?? '').trim();
    if (id.isEmpty) {
      throw const GoogleCalendarException(
        '.env に GOOGLE_OAUTH_CLIENT_ID を設定してください'
        '（Google Cloud Consoleで「デスクトップアプリ」種別のOAuthクライアントを作成）。',
      );
    }
    // デスクトップアプリのシークレットは機密ではないが、設定されていれば渡す
    return ClientId(id, secret.isEmpty ? null : secret);
  }

  // ------------------------------------------------ 資格情報の永続化

  Future<void> _saveCredentials(AccessCredentials c) async {
    final json = {
      'accessToken': {
        'type': c.accessToken.type,
        'data': c.accessToken.data,
        'expiry': c.accessToken.expiry.toIso8601String(),
      },
      'refreshToken': c.refreshToken,
      'idToken': c.idToken,
      'scopes': c.scopes,
    };
    await _storage.write(key: _credKey, value: jsonEncode(json));
  }

  Future<AccessCredentials?> _loadCredentials() async {
    final raw = await _storage.read(key: _credKey);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final at = j['accessToken'] as Map<String, dynamic>;
      return AccessCredentials(
        AccessToken(
          at['type'] as String,
          at['data'] as String,
          DateTime.parse(at['expiry'] as String).toUtc(),
        ),
        j['refreshToken'] as String?,
        (j['scopes'] as List).cast<String>(),
        idToken: j['idToken'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------ サインイン

  /// 保存済み資格情報があれば同意画面なしでクライアントを復元する
  Future<bool> trySilentSignIn() async {
    if (_client != null) return true;
    final creds = await _loadCredentials();
    if (creds == null) return false;
    try {
      final clientId = _clientId();
      // refreshTokenを使って自動更新するクライアントを構築
      _client = autoRefreshingClient(clientId, creds, http.Client());
      _client!.credentialUpdates.listen(_saveCredentials);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// ブラウザで同意画面を開き、ループバックで認可コードを受け取る
  Future<bool> signIn() async {
    try {
      final clientId = _clientId();
      final client = await clientViaUserConsent(
        clientId,
        _scopes,
        (url) async {
          // システムのデフォルトブラウザ（Chrome/Edge等）で同意画面を開く
          final uri = Uri.parse(url);
          if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
            throw const GoogleCalendarException('ブラウザを開けませんでした');
          }
        },
      );
      _client = client;
      client.credentialUpdates.listen(_saveCredentials);
      await _saveCredentials(client.credentials);
      return true;
    } on GoogleCalendarException {
      rethrow;
    } catch (e) {
      throw GoogleCalendarException('Googleサインインに失敗しました: $e');
    }
  }

  bool get isSignedIn => _client != null;

  Future<void> signOut() async {
    _client?.close();
    _client = null;
    await _storage.delete(key: _credKey);
  }

  // ------------------------------------------------ 予定取得

  Future<List<GoogleCalendarEvent>> fetchEvents() async {
    if (_client == null) {
      final restored = await trySilentSignIn();
      if (!restored) {
        throw const GoogleCalendarException(
          'Googleに未連携です。連携設定からサインインしてください。',
        );
      }
    }

    try {
      final now = DateTime.now();
      final result = await gcal.CalendarApi(_client!).events.list(
            'primary',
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
    } catch (e) {
      if (e is GoogleCalendarException) rethrow;
      throw GoogleCalendarException('Googleカレンダーの取得に失敗しました: $e');
    }
  }
}
