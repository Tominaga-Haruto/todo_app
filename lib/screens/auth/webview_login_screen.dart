import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../providers/service_providers.dart';
import '../../providers/session_providers.dart';
import '../../services/session_manager.dart';

/// PC版Chromeを装うUser-Agent。
/// WindowsのWebView2でデフォルトUAのままだと阪大サーバーに接続を切られる
/// （Aborted / connection was stopped）ため、明示的に指定する。
const String kDesktopChromeUserAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
    'AppleWebKit/537.36 (KHTML, like Gecko) '
    'Chrome/120.0.0.0 Safari/537.36';

/// KOAN / CLE のログインをWebViewで表示する画面。
///
/// ユーザー自身が統合認証（MFA含む）を通過し、ログイン完了を検知したら
/// CookieManagerからセッションCookieを取得して永続化する。
///
/// 【Windows(WebView2)対策】
/// - PC版ChromeのUAを明示（デフォルトUAだと接続がAbortされる）。
/// - onReceivedServerTrustAuthRequest で PROCEED を返し、SSL証明書エラーで
///   ブロックされないようにする。
/// - 読み込み前にキャッシュ・Cookieをクリアし、古いセッションの悪影響を防ぐ。
/// - InAppWebView は Expanded で高さ制約を与え、進捗は ValueNotifier で分離。
class WebViewLoginScreen extends ConsumerStatefulWidget {
  const WebViewLoginScreen({super.key, required this.target});

  final ScrapeTarget target;

  @override
  ConsumerState<WebViewLoginScreen> createState() => _WebViewLoginScreenState();
}

class _WebViewLoginScreenState extends ConsumerState<WebViewLoginScreen> {
  /// 進捗は setState を使わず Notifier で通知（WebViewを再構築しないため）
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);
  bool _saving = false;

  /// キャッシュ/Cookieクリア完了後に true。完了前はWebViewを生成しない。
  bool _cleared = false;

  @override
  void initState() {
    super.initState();
    _clearBeforeLoad();
  }

  /// WebView読み込み前にキャッシュとCookieをクリアする。
  Future<void> _clearBeforeLoad() async {
    try {
      await InAppWebViewController.clearAllCache();
      await CookieManager.instance().deleteAllCookies();
    } catch (_) {
      // プラットフォームによっては未対応でも続行
    }
    if (mounted) setState(() => _cleared = true);
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  String get _serviceName =>
      widget.target == ScrapeTarget.koan ? 'KOAN' : 'CLE';

  String get _startUrl => widget.target == ScrapeTarget.koan
      ? AppConstants.koanLoginUrl
      : AppConstants.cleLoginUrl;

  String get _serviceHost => widget.target == ScrapeTarget.koan
      ? 'koan.osaka-u.ac.jp'
      : 'cle.osaka-u.ac.jp';

  /// ログイン完了を判定してCookieを保存する。
  Future<void> _tryCaptureSession(WebUri? url) async {
    if (_saving || url == null) return;
    final urlStr = url.toString();

    final onAuthPage = urlStr.contains(AppConstants.idpHostFragment) ||
        urlStr.contains('login') ||
        urlStr.contains('sso');
    final onServiceHost = urlStr.contains(_serviceHost);
    if (onAuthPage || !onServiceHost) return;

    final cookies = await CookieManager.instance().getCookies(url: url);
    if (cookies.isEmpty) return;
    final cookieHeader =
        cookies.map((c) => '${c.name}=${c.value}').join('; ');
    final looksAuthenticated = cookies.any((c) =>
        c.name.toUpperCase().contains('SESSION') ||
        c.name.toUpperCase().contains('JSESSIONID') ||
        c.name.toUpperCase().contains('SHIB'));
    if (!looksAuthenticated) return;

    _saving = true;
    await ref
        .read(sessionManagerProvider)
        .saveCookie(widget.target, cookieHeader);
    await ref
        .read(connectionProvider.notifier)
        .onScrapeLoginSuccess(widget.target);

    if (!mounted) return;
    Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$_serviceName にログインしました')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$_serviceName ログイン')),
      body: Column(
        children: [
          ValueListenableBuilder<double>(
            valueListenable: _progress,
            builder: (context, value, _) {
              if (value >= 1.0) return const SizedBox(height: 0);
              return LinearProgressIndicator(value: value == 0 ? null : value);
            },
          ),
          Expanded(
            child: !_cleared
                // キャッシュ/Cookieクリア完了までは生成を待つ
                ? const Center(child: CircularProgressIndicator())
                : InAppWebView(
                    initialUrlRequest: URLRequest(url: WebUri(_startUrl)),
                    initialSettings: InAppWebViewSettings(
                      // PC版Chromeを装う（デフォルトUAだと接続がAbortされる）
                      userAgent: kDesktopChromeUserAgent,
                      javaScriptEnabled: true,
                      transparentBackground: false,
                      useShouldOverrideUrlLoading: true,
                      mediaPlaybackRequiresUserGesture: false,
                      supportZoom: true,
                      // キャッシュを使わず常に最新を取得
                      cacheEnabled: false,
                      clearCache: true,
                      // Cookie共有（統合認証のセッション保持に必要）
                      thirdPartyCookiesEnabled: true,
                      sharedCookiesEnabled: true,
                    ),
                    // SSL証明書エラーで遮断されないよう PROCEED
                    onReceivedServerTrustAuthRequest:
                        (controller, challenge) async {
                      return ServerTrustAuthResponse(
                        action: ServerTrustAuthResponseAction.PROCEED,
                      );
                    },
                    onProgressChanged: (controller, progress) {
                      _progress.value = progress / 100;
                    },
                    onLoadStop: (controller, url) =>
                        _tryCaptureSession(url),
                    onUpdateVisitedHistory:
                        (controller, url, isReload) =>
                            _tryCaptureSession(url),
                    onReceivedError: (controller, request, error) {
                      if (!mounted) return;
                      // メインフレーム以外のサブリソース失敗は無視して継続
                      if (request.isForMainFrame == false) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'ページの読み込みに失敗しました: ${error.description}'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// WebViewログインを開くヘルパー
Future<bool> openWebViewLogin(
  BuildContext context,
  ScrapeTarget target,
) async {
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => WebViewLoginScreen(target: target),
    ),
  );
  return result ?? false;
}
