import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:handai_task_app/app.dart';
import 'package:handai_task_app/providers/settings_providers.dart';
import 'package:handai_task_app/services/scrape_utils.dart';

void main() {
  testWidgets('アプリが起動しオンボーディングが表示される', (tester) async {
    await initializeDateFormatting('ja_JP');
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const HandaiTaskApp(),
      ),
    );

    expect(find.text('阪大タスク管理アプリへようこそ'), findsOneWidget);
  });

  group('日付の年補完（1年前バグ対策）', () {
    // 基準日を 2026-07-07 に固定
    const parser = ScrapeDateParser(now: null);

    test('直近未来の月日は今年になる', () {
      final p = ScrapeDateParser(now: DateTime(2026, 7, 7));
      final d = p.completeYear(7, 15, hour: 23, minute: 59);
      expect(d, DateTime(2026, 7, 15, 23, 59));
    });

    test('大きく過去の月日は翌年に補完される', () {
      // 基準7月に対し「1月」は半年前 → 翌年1月として扱う
      final p = ScrapeDateParser(now: DateTime(2026, 7, 7));
      final d = p.completeYear(1, 10);
      expect(d.year, 2027);
    });

    test('年つき文字列はそのままパースされる', () {
      final d = parser.parse('2025年12月1日 10:30');
      expect(d, DateTime(2025, 12, 1, 10, 30));
    });
  });
}
