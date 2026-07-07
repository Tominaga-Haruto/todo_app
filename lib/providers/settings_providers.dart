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
    await NotificationService.instance.rescheduleAssignmentReminders(
      assignments: ref.read(assignmentsProvider).valueOrNull ?? const [],
      settings: state,
    );
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
        NotificationSettingsNotifier.new);
