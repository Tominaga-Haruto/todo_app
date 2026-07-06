import 'package:flutter/material.dart';

/// KOANの掲示カテゴリ（KOANの実際の掲示種別に準拠）
enum NoticeCategory {
  cancellation('休講', Color(0xFFD32F2F), Icons.event_busy),
  supplementary('補講', Color(0xFF1976D2), Icons.event_repeat),
  roomChange('教室変更', Color(0xFFF57C00), Icons.swap_horiz),
  contact('連絡事項', Color(0xFF00796B), Icons.campaign_outlined),
  other('その他', Color(0xFF616161), Icons.info_outline);

  const NoticeCategory(this.label, this.color, this.icon);
  final String label;
  final Color color;
  final IconData icon;

  /// 休講・教室変更は強調表示の対象
  bool get isEmphasized => this == cancellation || this == roomChange;
}

/// KOANの掲示
class Notice {
  const Notice({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.postedAt,
    this.isImportant = false,
    this.isRead = false,
    this.isBookmarked = false,
  });

  final String id;
  final String title;
  final String body;
  final NoticeCategory category;
  final DateTime postedAt;

  /// AI自動振り分けで付与される重要バッジ
  final bool isImportant;
  final bool isRead;
  final bool isBookmarked;

  Notice copyWith({bool? isImportant, bool? isRead, bool? isBookmarked}) =>
      Notice(
        id: id,
        title: title,
        body: body,
        category: category,
        postedAt: postedAt,
        isImportant: isImportant ?? this.isImportant,
        isRead: isRead ?? this.isRead,
        isBookmarked: isBookmarked ?? this.isBookmarked,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'category': category.name,
        'postedAt': postedAt.toIso8601String(),
        'isImportant': isImportant,
        'isRead': isRead,
        'isBookmarked': isBookmarked,
      };

  factory Notice.fromJson(Map<String, dynamic> json) => Notice(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        category: NoticeCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => NoticeCategory.other,
        ),
        postedAt:
            DateTime.tryParse(json['postedAt'] as String? ?? '') ??
                DateTime.now(),
        isImportant: json['isImportant'] as bool? ?? false,
        isRead: json['isRead'] as bool? ?? false,
        isBookmarked: json['isBookmarked'] as bool? ?? false,
      );
}
