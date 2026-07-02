import 'package:flutter/material.dart';

import '../models/lecture.dart';
import '../screens/lectures/lecture_detail_screen.dart';

/// 授業1コマ分のタイル。タップで授業詳細へ。
class LectureTile extends StatelessWidget {
  const LectureTile({super.key, required this.lecture});

  final Lecture lecture;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: lecture.color.withValues(alpha: 0.15),
          child: Text(
            '${lecture.period}',
            style: TextStyle(
              color: lecture.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(lecture.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${lecture.timeRangeLabel}・${lecture.room}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LectureDetailScreen(lecture: lecture),
          ),
        ),
      ),
    );
  }
}
