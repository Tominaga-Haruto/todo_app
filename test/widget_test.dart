import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:handai_task_app/app.dart';
import 'package:handai_task_app/providers/settings_providers.dart';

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
}
