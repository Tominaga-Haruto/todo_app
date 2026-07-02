import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/settings.dart';
import '../services/notification_service.dart';
import 'assignment_providers.dart';

/// main() で必ず override される
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('main()でoverrideすること'),
);

/// 1秒ごとに現在時刻を流す（カウントダウン表示用）
final clockProvider = StreamProvider<DateTime>(
  (ref) => Stream<DateTime>.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  ),
);

/// 下部ナビの選択中タブ（初期値: ホーム = index 1）
final tabIndexProvider = StateProvider<int>((ref) => 1);

// ---------------------------------------------------------- オンボーディング

class OnboardingNotifier extends Notifier<bool> {
  static const _key = 'onboarding_done';

  @override
  bool build() =>
      ref.read(sharedPreferencesProvider).getBool(_key) ?? false;

  Future<void> complete() async {
    await ref.read(sharedPreferencesProvider).setBool(_key, true);
    state = true;
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);

// ---------------------------------------------------------------- 通知設定

class NotificationSettingsNotifier extends Notifier<NotificationSettings> {
  @override
  NotificationSettings build() => const NotificationSettings();

  Future<void> save({
    required Set<ReminderOption> reminders,
    required bool repeat,
  }) async {
    state = NotificationSettings(reminders: reminders, repeat: repeat);
    // 設定変更に合わせてローカル通知を予約し直す（モック）
    await NotificationService.instance.rescheduleAll(
      assignments: ref.read(assignmentsProvider),
      settings: state,
    );
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
        NotificationSettingsNotifier.new);

// ---------------------------------------------------------------- 連携設定

enum LinkTarget { koan, cle }

class LinkSettingsNotifier extends Notifier<LinkSettings> {
  @override
  LinkSettings build() => const LinkSettings();

  void setUrl(LinkTarget target, String url) {
    state = target == LinkTarget.koan
        ? state.copyWith(koanUrl: url)
        : state.copyWith(cleUrl: url);
  }

  /// オンボーディング最終ページからの一括設定
  void completeOnboarding({required String koanUrl, required String cleUrl}) {
    state = state.copyWith(
      koanUrl: koanUrl,
      cleUrl: cleUrl,
      koanConnected: true,
      cleConnected: true,
    );
  }

  /// 連携テスト（モック: 1.2秒待って成功にする）
  Future<bool> testConnection(LinkTarget target) async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    state = target == LinkTarget.koan
        ? state.copyWith(koanConnected: true)
        : state.copyWith(cleConnected: true);
    return true;
  }

  void toggleGoogleLink() =>
      state = state.copyWith(googleLinked: !state.googleLinked);
}

final linkSettingsProvider =
    NotifierProvider<LinkSettingsNotifier, LinkSettings>(
        LinkSettingsNotifier.new);
