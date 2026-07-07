import 'package:flutter/material.dart';

/// KOAN掲示のカテゴリ。
/// 「重要」はカテゴリではなく、AI重要判定 + ブックマークを統合表示する仮想タブなので
/// ここには含めない（notices_screen 側で特別扱い）。
enum NoticeCategory {
  lecture('授業', Color(0xFF1976D2), Icons.menu_book),
  personal('個別連絡', Color(0xFF00796B), Icons.mail_outline),
  academic('教務', Color(0xFF5E35B1), Icons.school_outlined),
  subProgram('副専攻副プログラム', Color(0xFF00838F), Icons.account_tree_outlined),
  teaching('教職', Color(0xFF6D4C41), Icons.cases_outlined),
  scholarship('奨学支援', Color(0xFF2E7D32), Icons.payments_outlined),
  career('キャリア支援', Color(0xFFEF6C00), Icons.work_outline),
  studentLife('学生生活', Color(0xFF0277BD), Icons.emoji_people_outlined),
  intlStudent('留学生向け', Color(0xFFAD1457), Icons.public_outlined),
  studyAbroad('海外留学', Color(0xFF283593), Icons.flight_takeoff_outlined),
  other('その他', Color(0xFF616161), Icons.info_outline);

  const NoticeCategory(this.label, this.color, this.icon);
  final String label;
  final Color color;
  final IconData icon;

  /// 休講・教室変更など、授業に関する掲示は強調表示の対象
  bool get isEmphasized => this == lecture;
}

/// KOANのカテゴリ表記 → enum への対応（スクレイピング時に使用）
extension NoticeCategoryX on NoticeCategory {
  static NoticeCategory fromKoanLabel(String label) {
    final l = label.trim();
    for (final c in NoticeCategory.values) {
      if (l.contains(c.label)) return c;
    }
    // 部分一致の補助ルール
    if (l.contains('休講') || l.contains('補講') || l.contains('教室')) {
      return NoticeCategory.lecture;
    }
    if (l.contains('奨学') || l.contains('授業料')) {
      return NoticeCategory.scholarship;
    }
    if (l.contains('就職') || l.contains('インターン')) {
      return NoticeCategory.career;
    }
    if (l.contains('留学')) return NoticeCategory.studyAbroad;
    return NoticeCategory.other;
  }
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
}

/// 掲示ごとのユーザー状態（既読/ブックマーク/重要）。
/// スクレイピングで取得する本文とは別に、ローカルで永続化する。
class NoticeFlags {
  const NoticeFlags({
    this.isRead = false,
    this.isBookmarked = false,
    this.isImportant = false,
  });

  final bool isRead;
  final bool isBookmarked;
  final bool isImportant;

  NoticeFlags copyWith({bool? isRead, bool? isBookmarked, bool? isImportant}) =>
      NoticeFlags(
        isRead: isRead ?? this.isRead,
        isBookmarked: isBookmarked ?? this.isBookmarked,
        isImportant: isImportant ?? this.isImportant,
      );

  Map<String, dynamic> toJson() => {
        'r': isRead,
        'b': isBookmarked,
        'i': isImportant,
      };

  factory NoticeFlags.fromJson(Map<String, dynamic> json) => NoticeFlags(
        isRead: json['r'] as bool? ?? false,
        isBookmarked: json['b'] as bool? ?? false,
        isImportant: json['i'] as bool? ?? false,
      );
}
