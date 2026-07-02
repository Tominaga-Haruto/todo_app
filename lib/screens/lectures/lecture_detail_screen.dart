import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../models/lecture.dart';

/// 授業詳細画面: 授業情報とKOANシラバスへのアクセス
class LectureDetailScreen extends StatelessWidget {
  const LectureDetailScreen({super.key, required this.lecture});

  final Lecture lecture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('授業詳細')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            color: lecture.color.withValues(alpha: 0.10),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lecture.name,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${weekdayLabel(lecture.weekday)}曜 ${lecture.period}限'
                    '（${lecture.timeRangeLabel}）',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: const Text('教室'),
                  subtitle: Text(lecture.room),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('担当教員'),
                  subtitle: Text(lecture.teacher),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.schedule_outlined),
                  title: const Text('時間'),
                  subtitle: Text(lecture.timeRangeLabel),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () =>
                  openExternalUrl(context, lecture.syllabusUrl),
              icon: const Icon(Icons.open_in_new),
              label: const Text('KOANシラバスを開く'),
            ),
          ),
        ],
      ),
    );
  }
}
