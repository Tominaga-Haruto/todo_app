import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../core/utils.dart';
import '../models/lecture.dart';
import 'service_providers.dart';
import 'settings_providers.dart';

/// KOANのiCalendarフィードから授業予定を取得するNotifier
class LecturesNotifier extends AsyncNotifier<List<Lecture>> {
  @override
  Future<List<Lecture>> build() async {
    final koanUrl = ref.watch(linkSettingsProvider.select((s) => s.koanUrl));
    if (koanUrl.trim().isEmpty) return const [];

    final events = await ref.read(icsServiceProvider).fetchEvents(koanUrl);
    final lectures = [
      for (final e in events)
        Lecture(
          id: e.uid,
          name: e.summary,
          start: e.start,
          end: e.end ?? e.start.add(const Duration(minutes: 90)),
          room: e.location,
          description: e.description,
          syllabusUrl: e.url,
        ),
    ]..sort((a, b) => a.start.compareTo(b.start));
    return lectures;
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final lecturesProvider =
    AsyncNotifierProvider<LecturesNotifier, List<Lecture>>(
        LecturesNotifier.new);

/// 今日の授業（開始時刻順）
final todayLecturesProvider = Provider<List<Lecture>>((ref) {
  final all = ref.watch(lecturesProvider).valueOrNull ?? const <Lecture>[];
  final today = dateOnly(DateTime.now());
  return all.where((l) => dateOnly(l.start) == today).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
});

/// 授業カレンダーの表示形式（週 / 月）
final lectureCalendarFormatProvider =
    StateProvider<CalendarFormat>((ref) => CalendarFormat.week);

/// 授業カレンダーに課題も表示するか
final showAssignmentsOnLectureCalendarProvider =
    StateProvider<bool>((ref) => true);

/// Google Calendar APIから取得した予定（連携ONのときのみ取得）
class GoogleEventsNotifier extends AsyncNotifier<List<GoogleCalendarEvent>> {
  @override
  Future<List<GoogleCalendarEvent>> build() async {
    final linked =
        ref.watch(linkSettingsProvider.select((s) => s.googleLinked));
    if (!linked) return const [];
    return ref.read(googleCalendarServiceProvider).fetchEvents();
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

final googleEventsProvider =
    AsyncNotifierProvider<GoogleEventsNotifier, List<GoogleCalendarEvent>>(
        GoogleEventsNotifier.new);
