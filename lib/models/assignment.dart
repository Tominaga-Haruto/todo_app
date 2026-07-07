import 'package:flutter/material.dart';

/// 課題の進捗ステータス
enum AssignmentStatus {
  notStarted('未着手', Color(0xFF757575), Icons.radio_button_unchecked),
  inProgress('進行中', Color(0xFFF57C00), Icons.timelapse),
  done('完了', Color(0xFF2E7D32), Icons.check_circle);

  const AssignmentStatus(this.label, this.color, this.icon);
  final String label;
  final Color color;
  final IconData icon;

  /// タップで循環させるための次ステータス
  AssignmentStatus get next =>
      AssignmentStatus.values[(index + 1) % AssignmentStatus.values.length];
}

/// 課題（CLEのスクレイピングで取得）
class Assignment {
  const Assignment({
    required this.id,
    required this.title,
    required this.courseName,
    required this.dueDate,
    this.status = AssignmentStatus.notStarted,
    this.description = '',
    this.url = '',
    this.score,
    this.maxScore = 100,
    this.source = 'CLE',
  });

  final String id;
  final String title;

  /// 科目名（何の授業の課題か）
  final String courseName;
  final DateTime dueDate;
  final AssignmentStatus status;
  final String description;
  final String url;

  /// CLEの評価（点数）。未採点なら null。
  final int? score;
  final int maxScore;
  final String source;

  bool get isDone => status == AssignmentStatus.done;

  Assignment copyWith({AssignmentStatus? status, int? score}) => Assignment(
        id: id,
        title: title,
        courseName: courseName,
        dueDate: dueDate,
        status: status ?? this.status,
        description: description,
        url: url,
        score: score ?? this.score,
        maxScore: maxScore,
        source: source,
      );
}
