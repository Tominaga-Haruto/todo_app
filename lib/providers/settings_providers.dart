import 'dart:convert';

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
  bool build() => ref.read(sharedPreferencesProvider).getBool(_key) ?? false;

  Future<void> complete() async {
    await ref.read(sharedPreferencesProvider).setBool(_key, true);
    state = true;
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);

// ------------------------------------------------------ 課題リマインダー設定

class NotificationSettingsNotifier extends Notifier<NotificationSettings> {
  static const _key = 'notification_settings';

  @override
  NotificationSettings build() {
    final stored = ref.read(sharedPreferencesProvider).getString(_key);
    if (stored == null) return const NotificationSettings();
    try {
      return NotificationSettings.fromJson(
        jsonDecode(stored) as Map<String, dynamic>,
      );
    } catch (_) {
      return const NotificationSettings();
    }
  }

  Future<void> save(NotificationSettings settings) async {
    state = settings;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(settings.toJson()));
    // 設定変更に合わせてローカル通知を実際に予約し直す
    await NotificationService.instance.rescheduleAssignmentReminders(
      assignments: ref.read(assignmentsProvider).valueOrNull ?? const [],
      settings: state,
    );
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
        NotificationSettingsNotifier.new);

// ------------------------------------------------------------ 掲示の通知設定

class NoticeNotificationSettingsNotifier
    extends Notifier<NoticeNotificationSettings> {
  static const _key = 'notice_notification_settings';

  @override
  NoticeNotificationSettings build() {
    final stored = ref.read(sharedPreferencesProvider).getString(_key);
    if (stored == null) return const NoticeNotificationSettings();
    try {
      return NoticeNotificationSettings.fromJson(
        jsonDecode(stored) as Map<String, dynamic>,
      );
    } catch (_) {
      return const NoticeNotificationSettings();
    }
  }

  Future<void> save(NoticeNotificationSettings settings) async {
    state = settings;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(settings.toJson()));
  }
}

final noticeNotificationSettingsProvider = NotifierProvider<
    NoticeNotificationSettingsNotifier,
    NoticeNotificationSettings>(NoticeNotificationSettingsNotifier.new);

// ---------------------------------------------------------------- 連携設定

enum LinkTarget { koan, cle }

class LinkSettingsNotifier extends Notifier<LinkSettings> {
  static const _koanKey = 'link_koan_url';
  static const _cleKey = 'link_cle_url';
  static const _googleKey = 'link_google_linked';

  @override
  LinkSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return LinkSettings(
      koanUrl: prefs.getString(_koanKey) ?? '',
      cleUrl: prefs.getString(_cleKey) ?? '',
      googleLinked: prefs.getBool(_googleKey) ?? false,
    );
  }

  Future<void> setUrl(LinkTarget target, String url) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (target == LinkTarget.koan) {
      state = state.copyWith(koanUrl: url);
      await prefs.setString(_koanKey, url);
    } else {
      state = state.copyWith(cleUrl: url);
      await prefs.setString(_cleKey, url);
    }
  }

  /// オンボーディング最終ページからの一括設定
  Future<void> completeOnboarding({
    required String koanUrl,
    required String cleUrl,
  }) async {
    final prefs = ref.read(sharedPreferencesProvider);
    state = state.copyWith(koanUrl: koanUrl, cleUrl: cleUrl);
    await prefs.setString(_koanKey, koanUrl);
    await prefs.setString(_cleKey, cleUrl);
  }

  Future<void> toggleGoogleLink() async {
    state = state.copyWith(googleLinked: !state.googleLinked);
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_googleKey, state.googleLinked);
  }
}

final linkSettingsProvider =
    NotifierProvider<LinkSettingsNotifier, LinkSettings>(
        LinkSettingsNotifier.new);
