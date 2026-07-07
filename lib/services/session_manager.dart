import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// スクレイピング対象サービス
enum ScrapeTarget {
  koan('koan'),
  cle('cle');

  const ScrapeTarget(this.key);
  final String key;
}

/// WebViewログインで取得したセッションCookieを安全に永続化する。
///
/// flutter_secure_storage を使用（iOS: Keychain / Android: EncryptedSharedPreferences
/// / Windows: DPAPI）。Cookie文字列は "name=value; name2=value2" 形式で保持し、
/// スクレイピング時に Cookie ヘッダとして送信する。
class SessionManager {
  SessionManager({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  String _cookieKey(ScrapeTarget t) => 'session_cookie_${t.key}';

  Future<void> saveCookie(ScrapeTarget target, String cookieHeader) =>
      _storage.write(key: _cookieKey(target), value: cookieHeader);

  Future<String?> readCookie(ScrapeTarget target) =>
      _storage.read(key: _cookieKey(target));

  Future<void> clear(ScrapeTarget target) =>
      _storage.delete(key: _cookieKey(target));

  Future<bool> hasSession(ScrapeTarget target) async {
    final c = await readCookie(target);
    return c != null && c.isNotEmpty;
  }
}
