import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/settings_providers.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 日本語の日付フォーマット初期化（intl / table_calendar 用）
  await initializeDateFormatting('ja_JP');

  // APIキー等の機密情報を .env から読み込む（未作成でも起動は継続）
  await dotenv.load(fileName: '.env', isOptional: true);

  // ローカルプッシュ通知の初期化（タイムゾーン設定・権限リクエスト）
  await NotificationService.instance.init();

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const HandaiTaskApp(),
    ),
  );
}
