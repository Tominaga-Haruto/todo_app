import 'package:flutter/material.dart';

/// 授業（週次の時間割エントリとして表現）
class Lecture {
  const Lecture({
    required this.id,
    required this.name,
    required this.room,
    required this.teacher,
    required this.weekday,
    required this.period,
    required this.color,
    this.syllabusUrl = '',
  });

  final String id;
  final String name;
  final String room;
  final String teacher;

  /// DateTime.monday(1) 〜 DateTime.sunday(7)
  final int weekday;

  /// 1〜5限
  final int period;
  final Color color;
  final String syllabusUrl;

  /// 阪大の時限 → 時刻
  static const Map<int, (String, String)> periodTimes = {
    1: ('08:50', '10:20'),
    2: ('10:30', '12:00'),
    3: ('13:30', '15:00'),
    4: ('15:10', '16:40'),
    5: ('16:50', '18:20'),
  };

  String get startLabel => periodTimes[period]!.$1;
  String get endLabel => periodTimes[period]!.$2;
  String get timeRangeLabel => '$startLabel〜$endLabel';
}

/// Googleカレンダーから統合表示する予定（モック）
class GoogleCalendarEvent {
  const GoogleCalendarEvent({
    required this.title,
    required this.weekday,
    required this.timeLabel,
  });

  final String title;
  final int weekday;
  final String timeLabel;
}
