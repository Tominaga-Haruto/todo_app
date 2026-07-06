import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// 授業（KOANのiCalendarフィードから取得する日時ベースの予定）
class Lecture {
  const Lecture({
    required this.id,
    required this.name,
    required this.start,
    required this.end,
    this.room = '',
    this.teacher = '',
    this.description = '',
    this.syllabusUrl = '',
  });

  final String id;
  final String name;
  final DateTime start;
  final DateTime end;
  final String room;
  final String teacher;
  final String description;
  final String syllabusUrl;

  static const List<Color> _palette = [
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFE53935),
    Color(0xFF8E24AA),
    Color(0xFFF4511E),
    Color(0xFF00897B),
    Color(0xFF3949AB),
    Color(0xFF00ACC1),
  ];

  /// 授業名から安定的に決まる表示色
  Color get color => _palette[name.hashCode.abs() % _palette.length];

  String get timeRangeLabel =>
      '${DateFormat('HH:mm').format(start)}〜${DateFormat('HH:mm').format(end)}';
}

/// Google Calendar APIから統合表示する予定
class GoogleCalendarEvent {
  const GoogleCalendarEvent({
    required this.id,
    required this.title,
    required this.start,
    this.end,
    this.isAllDay = false,
  });

  final String id;
  final String title;
  final DateTime start;
  final DateTime? end;
  final bool isAllDay;

  String get timeRangeLabel {
    if (isAllDay) return '終日';
    final startLabel = DateFormat('HH:mm').format(start);
    if (end == null) return startLabel;
    return '$startLabel〜${DateFormat('HH:mm').format(end!)}';
  }
}
