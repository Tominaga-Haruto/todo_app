import 'package:flutter/material.dart';

/// カレンダーのセル内に予定名テキストを直接表示するビルダー（ドット表示の代替）。
///
/// 視認性重視: 各ラベルは「ソリッドな背景色 + 白抜き文字」で描画し、
/// 薄くて見づらい問題を解消する。見切れは許容する。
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
    bottom: 2,
    left: 2,
    right: 2,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final event in events.take(maxLabels))
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
            decoration: BoxDecoration(
              // ソリッドな背景色（薄い半透明ではない）
              color: colorOf?.call(event) ?? scheme.primary,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              labelOf(event),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: const TextStyle(
                fontSize: 9,
                height: 1.15,
                fontWeight: FontWeight.w700,
                // 白抜きでコントラストを最大化
                color: Colors.white,
              ),
            ),
          ),
        if (events.length > maxLabels)
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '他${events.length - maxLabels}件',
              style: const TextStyle(
                fontSize: 8,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
      ],
    ),
  );
}
