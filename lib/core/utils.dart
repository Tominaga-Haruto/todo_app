import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

/// 「7月2日(木)」形式
String dateLabel(DateTime d) => DateFormat('M月d日(E)', 'ja_JP').format(d);

/// 「23:59」形式
String timeLabel(DateTime d) => DateFormat('HH:mm').format(d);

/// 「7月2日(木) 23:59」形式
String dateTimeLabel(DateTime d) => '${dateLabel(d)} ${timeLabel(d)}';

/// 曜日ラベル（月〜日）
String weekdayLabel(int weekday) =>
    const ['月', '火', '水', '木', '金', '土', '日'][weekday - 1];

/// 時刻を落とした日付のみの DateTime
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 締切までの残り時間ラベル
String formatCountdown(Duration d) {
  if (d.isNegative) return '期限切れ';
  final days = d.inDays;
  final hours = d.inHours % 24;
  final minutes = d.inMinutes % 60;
  final seconds = d.inSeconds % 60;
  if (days > 0) return 'あと $days日 $hours時間 $minutes分';
  if (d.inHours > 0) return 'あと $hours時間 $minutes分 $seconds秒';
  return 'あと $minutes分 $seconds秒';
}

/// Durationを「1日」「2時間」「90分」「1日6時間」のような日本語ラベルに変換
String durationLabel(Duration d) {
  final days = d.inDays;
  final hours = d.inHours % 24;
  final minutes = d.inMinutes % 60;
  final parts = <String>[
    if (days > 0) '$days日',
    if (hours > 0) '$hours時間',
    if (minutes > 0) '$minutes分',
  ];
  if (parts.isEmpty) return '0分';
  return parts.join();
}

/// 通知タイミング用「◯◯前」ラベル
String reminderLabel(Duration d) => '${durationLabel(d)}前';

/// 外部ブラウザでURLを開く。失敗時はSnackBarを表示。
Future<void> openExternalUrl(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) throw Exception('launch failed');
  } catch (_) {
    messenger.showSnackBar(
      SnackBar(content: Text('リンクを開けませんでした: $url')),
    );
  }
}
