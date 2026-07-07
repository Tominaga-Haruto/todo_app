import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/lecture_providers.dart';
import '../../providers/service_providers.dart';
import '../../providers/session_providers.dart';
import '../../providers/settings_providers.dart';
import '../../services/google_calendar_service.dart';
import '../../services/session_manager.dart';
import '../auth/webview_login_screen.dart';

/// 初回起動時のオンボーディング。
/// スプラッシュ的な紹介 → KOAN/CLEのWebViewログイン → Google OAuth連携への導線。
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;
  static const _pageCount = 2;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(onboardingProvider.notifier).complete();
  }

  void _next() => _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8, top: 4),
                child: TextButton(
                  onPressed: _finish,
                  child: const Text('スキップ'),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _IntroPage(onNext: _next),
                  _ConnectPage(onFinish: _finish),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                children: [
                  for (var i = 0; i < _pageCount; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: i == _page ? 24 : 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: i == _page
                            ? scheme.primary
                            : scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.onNext});

  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: scheme.primaryContainer,
            child: Icon(Icons.school, size: 44, color: scheme.primary),
          ),
          const SizedBox(height: 24),
          Text(
            '阪大タスク管理アプリへようこそ',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            'KOAN・CLEにログインすると、課題・授業・掲示をまとめて管理できます。'
            'ログイン情報はアプリに保存されず、端末内のセッションのみを安全に保持します。',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 32),
          const _FeatureRow(
            icon: Icons.notifications_active_outlined,
            text: '課題の締切をプッシュ通知でお知らせ',
          ),
          const _FeatureRow(
            icon: Icons.calendar_month_outlined,
            text: '授業・課題をカレンダーで一元管理',
          ),
          const _FeatureRow(
            icon: Icons.auto_awesome_outlined,
            text: 'AIが重要な掲示を自動で振り分け',
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onNext,
              child: const Text('次へ'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// 連携導線ページ: KOAN/CLE WebViewログイン + Google OAuth
class _ConnectPage extends ConsumerStatefulWidget {
  const _ConnectPage({required this.onFinish});

  final VoidCallback onFinish;

  @override
  ConsumerState<_ConnectPage> createState() => _ConnectPageState();
}

class _ConnectPageState extends ConsumerState<_ConnectPage> {
  bool _googleBusy = false;

  Future<void> _connectGoogle() async {
    setState(() => _googleBusy = true);
    try {
      final ok = await ref.read(googleCalendarServiceProvider).signIn();
      if (ok) {
        await ref.read(connectionProvider.notifier).onGoogleChanged();
        ref.invalidate(googleEventsProvider);
      }
    } on GoogleCalendarException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final conn = ref.watch(connectionStateProvider);

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      children: [
        Text(
          'サービスと連携',
          style: theme.textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          '各サービスにログインして、データの取得を開始します。あとから連携設定でも変更できます。',
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        _ConnectTile(
          icon: Icons.school_outlined,
          title: 'KOAN',
          subtitle: '授業日程・掲示',
          connected: conn.koan,
          onConnect: () => openWebViewLogin(context, ScrapeTarget.koan),
        ),
        const SizedBox(height: 12),
        _ConnectTile(
          icon: Icons.laptop_mac_outlined,
          title: 'CLE',
          subtitle: '課題・期限',
          connected: conn.cle,
          onConnect: () => openWebViewLogin(context, ScrapeTarget.cle),
        ),
        const SizedBox(height: 12),
        _ConnectTile(
          icon: Icons.event_outlined,
          title: 'Googleカレンダー',
          subtitle: '自分の予定を統合表示（任意）',
          connected: conn.google,
          busy: _googleBusy,
          onConnect: _connectGoogle,
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: widget.onFinish,
            icon: const Icon(Icons.rocket_launch_outlined),
            label: const Text('はじめる'),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            '未連携でもあとから設定できます',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _ConnectTile extends StatelessWidget {
  const _ConnectTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.connected,
    required this.onConnect,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool connected;
  final bool busy;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor =
        connected ? const Color(0xFF2E7D32) : theme.colorScheme.outline;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: statusColor.withValues(alpha: 0.15),
              child: Icon(connected ? Icons.check_circle : icon,
                  color: statusColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (busy)
              const Padding(
                padding: EdgeInsets.all(8),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (connected)
              const Icon(Icons.check, color: Color(0xFF2E7D32))
            else
              FilledButton.tonal(
                onPressed: onConnect,
                child: const Text('ログイン'),
              ),
          ],
        ),
      ),
    );
  }
}
