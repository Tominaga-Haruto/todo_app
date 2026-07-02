import '../models/notice.dart';

/// Gemini API を使った掲示の重要度自動判定（モック実装）。
///
/// 本番実装では pubspec に `http` を追加し、以下のエンドポイントへPOSTする想定:
///
/// ```
/// POST https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$GEMINI_API_KEY
/// body: {
///   "contents": [{
///     "parts": [{
///       "text": "以下の掲示一覧から、条件「<ユーザー入力>」に合致する重要な掲示のIDをJSON配列で返して: <掲示一覧>"
///     }]
///   }]
/// }
/// ```
class GeminiService {
  /// ユーザーが入力した条件・キーワードに基づき、重要な掲示のID集合を返す。
  Future<Set<String>> pickImportantNoticeIds({
    required List<Notice> notices,
    required String condition,
  }) async {
    // API呼び出しの代わりに待機（モック）
    await Future<void>.delayed(const Duration(milliseconds: 1500));

    final keywords = condition
        .split(RegExp(r'[\s,、。]+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final result = <String>{};
    for (final n in notices) {
      final hitsKeyword =
          keywords.any((k) => n.title.contains(k) || n.body.contains(k));
      // 休講・教室変更はキーワードに関わらず重要扱い（モックの判定ルール）
      if (hitsKeyword || n.category.isEmphasized) {
        result.add(n.id);
      }
    }
    return result;
  }
}
