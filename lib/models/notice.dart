import 'package:flutter/material.dart';

/// KOAN掲示のカテゴリ
enum NoticeCategory {
  cancellation('休講', Color(0xFFD32F2F), Icons.event_busy),
  roomChange('教室変更', Color(0xFFF57C00), Icons.swap_horiz),
  call('呼出', Color(0xFF7B1FA2), Icons.notifications_active),
  lecture('授業', Color(0xFF1976D2), Icons.menu_book),
  office('事務', Color(0xFF00796B), Icons.account_balance),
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
  });

  final String id;
  final String title;
  final String body;
  final NoticeCategory category;
  final DateTime postedAt;

  /// Gemini APIによるAI振り分けで付与される重要バッジ
  final bool isImportant;
  final bool isRead;

  Notice copyWith({bool? isImportant, bool? isRead}) => Notice(
        id: id,
        title: title,
        body: body,
        category: category,
        postedAt: postedAt,
        isImportant: isImportant ?? this.isImportant,
        isRead: isRead ?? this.isRead,
      );
}
