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

/// CLE添付ファイル（iCalendarには含まれないため、現状は常に空）
class AttachmentFile {
  const AttachmentFile({required this.name, required this.sizeLabel});

  final String name;
  final String sizeLabel;

  IconData get icon {
    final ext = name.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'csv':
      case 'xlsx':
        return Icons.table_chart;
      case 'zip':
        return Icons.folder_zip;
      case 'png':
      case 'jpg':
        return Icons.image;
      case 'docx':
        return Icons.description;
      default:
        return Icons.insert_drive_file;
    }
  }
}

/// 課題（CLEのiCalendarフィードから取得）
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
    this.attachments = const [],
    this.source = 'CLE',
  });

  final String id;
  final String title;
  final String courseName;
  final DateTime dueDate;
  final AssignmentStatus status;
  final String description;

  /// iCalendarのURLプロパティ（課題ページへのリンク）
  final String url;

  /// CLEの評価（点数）。iCalendarには含まれないため現状は常にnull。
  final int? score;
  final int maxScore;
  final List<AttachmentFile> attachments;

  /// 'CLE' または 'KOAN'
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
        attachments: attachments,
        source: source,
      );
}
