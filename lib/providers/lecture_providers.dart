import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/lecture.dart';
import '../services/mock_data.dart';

final lecturesProvider = Provider<List<Lecture>>((ref) => MockData.lectures());

/// 今日の授業（時限順）
final todayLecturesProvider = Provider<List<Lecture>>((ref) {
  final weekday = DateTime.now().weekday;
  final list = ref
      .watch(lecturesProvider)
      .where((l) => l.weekday == weekday)
      .toList()
    ..sort((a, b) => a.period.compareTo(b.period));
  return list;
});

/// 授業カレンダーの表示形式（週 / 月）
final lectureCalendarFormatProvider =
    StateProvider<CalendarFormat>((ref) => CalendarFormat.week);

/// 授業カレンダーに課題も表示するか
final showAssignmentsOnLectureCalendarProvider =
    StateProvider<bool>((ref) => true);

/// Googleカレンダーの予定（モック）
final googleEventsProvider =
    Provider<List<GoogleCalendarEvent>>((ref) => MockData.googleEvents());
