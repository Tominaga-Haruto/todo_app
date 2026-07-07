import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/assignment_providers.dart';
import '../providers/lecture_providers.dart';
import '../providers/notice_providers.dart';
import '../providers/settings_providers.dart';
import '../widgets/link_settings_sheet.dart';
import '../widgets/notification_settings_sheet.dart';
import 'assignments/assignments_screen.dart';
import 'home/home_screen.dart';
import 'lectures/lectures_screen.dart';
import 'notices/notices_screen.dart';

/// 共通レイアウト: 上部ヘッダー（再取得 / 通知設定 / 連携設定）+ 下部4タブナビ
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const _titles = ['課題', '阪大タスク', '授業カレンダー', '学内掲示'];

  void _openSheet(BuildContext context, Widget sheet) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => sheet,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tabIndexProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[index]),
        actions: [
          IconButton(
            tooltip: 'データを再取得',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(assignmentsProvider);
              ref.invalidate(lecturesProvider);
              ref.invalidate(noticesProvider);
              ref.invalidate(googleEventsProvider);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('データを再取得しています...')),
              );
            },
          ),
          IconButton(
            tooltip: '通知設定',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () =>
                _openSheet(context, const NotificationSettingsSheet()),
          ),
          // 歯車アイコン: KOAN / CLE / Google 連携設定
          IconButton(
            tooltip: '連携設定',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openSheet(context, const LinkSettingsSheet()),
          ),
        ],
      ),
      body: IndexedStack(
        index: index,
        children: const [
          AssignmentsScreen(),
          HomeScreen(),
          LecturesScreen(),
          NoticesScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) =>
            ref.read(tabIndexProvider.notifier).state = i,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: '課題',
          ),
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'ホーム',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: '授業',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: '掲示',
          ),
        ],
      ),
    );
  }
}
