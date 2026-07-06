import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../core/utils.dart';
import '../../providers/settings_providers.dart';

/// 初回起動時のオンボーディング。
/// KOAN / CLE への直接アクセスボタンと、.ics URLの取得手順を案内する。
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  final _koanController = TextEditingController();
  final _cleController = TextEditingController();
  int _page = 0;

  static const _pageCount = 4;

  @override
  void dispose() {
    _pageController.dispose();
    _koanController.dispose();
    _cleController.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    await ref.read(linkSettingsProvider.notifier).completeOnboarding(
          koanUrl: _koanController.text.trim(),
          cleUrl: _cleController.text.trim(),
        );
    // 完了フラグを保存すると app.dart が MainShell に切り替える
    await ref.read(onboardingProvider.notifier).complete();
  }

  void _next() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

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
                  onPressed: _complete,
                  child: const Text('スキップ'),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  const _IntroPage(),
                  const _StepsPage(
                    icon: Icons.school_outlined,
                    title: 'KOANとの連携',
                    subtitle: '授業日程を自動取得するため、KOANのカレンダー共有URL（.ics）を取得します',
                    linkLabel: 'KOANをブラウザで開く',
                    linkUrl: AppConstants.koanUrl,
                    steps: [
                      '下のボタンからKOANにログイン',
                      '「スケジュール」→「カレンダー連携（iCal）」を開く',
                      '表示された .ics 形式のURLをコピー',
                      '最後のページの入力欄に貼り付け',
                    ],
                  ),
                  const _StepsPage(
                    icon: Icons.laptop_mac_outlined,
                    title: 'CLEとの連携',
                    subtitle: '課題の期限を自動取得するため、CLEのカレンダー共有URL（.ics）を取得します',
                    linkLabel: 'CLEをブラウザで開く',
                    linkUrl: AppConstants.cleUrl,
                    steps: [
                      '下のボタンからCLEにログイン',
                      'カレンダー画面の「カレンダーのエクスポート」を選択',
                      '発行された .ics 形式のURLをコピー',
                      '最後のページの入力欄に貼り付け',
                    ],
                  ),
                  _FormPage(
                    koanController: _koanController,
                    cleController: _cleController,
                    onComplete: _complete,
                  ),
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
                  const Spacer(),
                  if (_page < _pageCount - 1)
                    FilledButton(onPressed: _next, child: const Text('次へ')),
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
  const _IntroPage();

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
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'KOANやCLEに毎回ログインしなくても、課題・授業・掲示をまとめて確認できるアプリです。',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          const _FeatureRow(
            icon: Icons.notifications_active_outlined,
            text: '課題の締切をプッシュ通知でお知らせ',
          ),
          const _FeatureRow(
            icon: Icons.calendar_month_outlined,
            text: '授業・休講・課題をカレンダーで一元管理',
          ),
          const _FeatureRow(
            icon: Icons.auto_awesome_outlined,
            text: 'AIが重要な掲示を自動で振り分け',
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

class _StepsPage extends StatelessWidget {
  const _StepsPage({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.steps,
    required this.linkLabel,
    required this.linkUrl,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<String> steps;
  final String linkLabel;
  final String linkUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: scheme.primaryContainer,
          child: Icon(icon, size: 36, color: scheme.primary),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        // 直接アクセスボタン（ブラウザ起動）
        FilledButton.tonalIcon(
          onPressed: () => openExternalUrl(context, linkUrl),
          icon: const Icon(Icons.open_in_new),
          label: Text(linkLabel),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < steps.length; i++)
                ListTile(
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: scheme.primary,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                  title: Text(steps[i]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FormPage extends StatelessWidget {
  const _FormPage({
    required this.koanController,
    required this.cleController,
    required this.onComplete,
  });

  final TextEditingController koanController;
  final TextEditingController cleController;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      children: [
        Text(
          '連携URLの入力',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '前のページの手順でコピーしたカレンダー共有URL（.ics）を貼り付けてください。',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: koanController,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'KOAN カレンダー共有URL (.ics)',
            hintText: 'https://koan.osaka-u.ac.jp/... (.ics)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: cleController,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'CLE カレンダー共有URL (.ics)',
            hintText: 'https://www.cle.osaka-u.ac.jp/... (.ics)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '※ URLはあとからヘッダーの歯車（連携設定）ボタンでいつでも変更・接続テストできます',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onComplete,
            icon: const Icon(Icons.rocket_launch_outlined),
            label: const Text('連携して始める'),
          ),
        ),
      ],
    );
  }
}
