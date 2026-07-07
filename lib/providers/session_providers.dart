import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/session_manager.dart';
import 'service_providers.dart';

/// KOAN / CLE / Google の接続状態
class ConnectionState {
  const ConnectionState({
    this.koan = false,
    this.cle = false,
    this.google = false,
  });

  final bool koan;
  final bool cle;
  final bool google;

  bool get anyScrapeConnected => koan || cle;

  ConnectionState copyWith({bool? koan, bool? cle, bool? google}) =>
      ConnectionState(
        koan: koan ?? this.koan,
        cle: cle ?? this.cle,
        google: google ?? this.google,
      );
}

/// セッションCookieの有無・Googleサインイン状態を集約するNotifier。
/// WebViewログイン成功やサインアウト時に refresh() を呼んで更新する。
/// 課題/授業/掲示の各Notifierはこの状態を watch しているため、
/// ここが更新されると自動的にデータが再取得される。
class ConnectionNotifier extends AsyncNotifier<ConnectionState> {
  @override
  Future<ConnectionState> build() async {
    final session = ref.watch(sessionManagerProvider);
    final koan = await session.hasSession(ScrapeTarget.koan);
    final cle = await session.hasSession(ScrapeTarget.cle);
    var google = false;
    try {
      google =
          await ref.watch(googleCalendarServiceProvider).trySilentSignIn();
    } catch (_) {
      google = false;
    }
    return ConnectionState(koan: koan, cle: cle, google: google);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  /// WebViewログイン成功後に呼ぶ
  Future<void> onScrapeLoginSuccess(ScrapeTarget target) => refresh();

  Future<void> disconnect(ScrapeTarget target) async {
    await ref.read(sessionManagerProvider).clear(target);
    await refresh();
  }

  /// Googleサインイン状態の変化を反映
  Future<void> onGoogleChanged() => refresh();
}

final connectionProvider =
    AsyncNotifierProvider<ConnectionNotifier, ConnectionState>(
        ConnectionNotifier.new);

/// 接続状態を同期的に読むためのヘルパー（未取得時は全false）
final connectionStateProvider = Provider<ConnectionState>((ref) {
  return ref.watch(connectionProvider).valueOrNull ?? const ConnectionState();
});
