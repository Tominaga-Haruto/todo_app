import 'package:flutter/material.dart';

/// 月別・週別カレンダーのセル内に予定名テキストを直接表示するためのビルダー。
/// ドット表示の代わりに使用する（見切れは許容する仕様）。
///
/// table_calendar の `CalendarBuilders.markerBuilder` に渡して使う。
Widget? buildCalendarEventLabels({
  required BuildContext context,
  required List<Object?> events,
  required String Function(Object? event) labelOf,
  Color Function(Object? event)? colorOf,
  int maxLabels = 2,
}) {
  if (events.isEmpty) return null;
  final scheme = Theme.of(context).colorScheme;

  return Positioned(
    bottom: 1,
    left: 1,
    right: 1,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final event in events.take(maxLabels))
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 1),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            decoration: BoxDecoration(
              color: (colorOf?.call(event) ?? scheme.primary)
                  .withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              labelOf(event),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: TextStyle(
                fontSize: 8,
                height: 1.1,
                fontWeight: FontWeight.w600,
                color: colorOf?.call(event) ?? scheme.primary,
              ),
            ),
          ),
        if (events.length > maxLabels)
          Text(
            '+${events.length - maxLabels}',
            style: TextStyle(
              fontSize: 8,
              height: 1.1,
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    ),
  );
}
