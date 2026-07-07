/// スクレイピングした文字列を日付・時刻へ変換するユーティリティ。
///
/// 【重要】CLE/KOANのHTMLでは年が省略されている（例: 「07/15 23:59」「7月15日」）
/// ことが多く、単純にパースすると DateTime.now().year 以外は補完されず、
/// あるいは去年の日付として扱われて「1年前の課題が表示される」バグの原因になる。
/// ここでは常に現在日を基準に、妥当な年を厳密に補完する。
class ScrapeDateParser {
  const ScrapeDateParser({this.now});

  /// テスト用に現在時刻を差し替え可能
  final DateTime? now;

  DateTime get _now => now ?? DateTime.now();

  /// 年が省略された「月・日(+時刻)」文字列を、現在を基準に補完してDateTimeにする。
  ///
  /// 補完ルール:
  /// - まず現在の年で日付を作る。
  /// - その日付が現在より [pastGrace]（既定90日）以上「過去」なら、翌年扱いにする。
  ///   （課題・予定は基本的に未来〜直近のものなので、大きく過去のものは翌年の同月日と解釈）
  /// - 逆に現在より [futureGrace]（既定300日）以上「未来」なら、前年扱いにする。
  ///   （年をまたいだ直後に前年12月の項目を見るケースの救済）
  DateTime completeYear(
    int month,
    int day, {
    int hour = 0,
    int minute = 0,
    Duration pastGrace = const Duration(days: 90),
    Duration futureGrace = const Duration(days: 300),
  }) {
    final base = _now;
    var candidate = DateTime(base.year, month, day, hour, minute);

    if (base.difference(candidate) > pastGrace) {
      // 大きく過去 → 翌年の同月日
      candidate = DateTime(base.year + 1, month, day, hour, minute);
    } else if (candidate.difference(base) > futureGrace) {
      // 大きく未来 → 前年の同月日
      candidate = DateTime(base.year - 1, month, day, hour, minute);
    }
    return candidate;
  }

  /// 様々な書式の日付文字列をパースする。パースできなければ null。
  ///
  /// 対応例:
  ///   2026-07-15T23:59:00 / 2026/07/15 23:59 / 2026年7月15日 23:59
  ///   07/15 23:59 / 7月15日(火) 23:59 / 07-15 / 7/15
  DateTime? parse(String? raw) {
    if (raw == null) return null;
    final s = raw.trim();
    if (s.isEmpty) return null;

    // ISO8601 / 標準形式（年あり）を最優先
    final iso = DateTime.tryParse(s.replaceFirst(' ', 'T'));
    if (iso != null) return iso;

    // 年あり: 2026年7月15日 / 2026/7/15 / 2026-07-15 (+ 時刻)
    final withYear = RegExp(
      r'(\d{4})[年/\-\.](\d{1,2})[月/\-\.](\d{1,2})日?'
      r'(?:[\sT]+(\d{1,2}):(\d{2}))?',
    ).firstMatch(s);
    if (withYear != null) {
      return DateTime(
        int.parse(withYear.group(1)!),
        int.parse(withYear.group(2)!),
        int.parse(withYear.group(3)!),
        int.tryParse(withYear.group(4) ?? '') ?? 0,
        int.tryParse(withYear.group(5) ?? '') ?? 0,
      );
    }

    // 年なし: 7月15日 / 07/15 / 7-15 (+ 時刻) → 年を厳密補完
    final noYear = RegExp(
      r'(\d{1,2})[月/\-\.](\d{1,2})日?'
      r'(?:[\s(（].*?)?'
      r'(?:[\sT]+(\d{1,2}):(\d{2}))?',
    ).firstMatch(s);
    if (noYear != null) {
      return completeYear(
        int.parse(noYear.group(1)!),
        int.parse(noYear.group(2)!),
        hour: int.tryParse(noYear.group(3) ?? '') ?? 0,
        minute: int.tryParse(noYear.group(4) ?? '') ?? 0,
      );
    }
    return null;
  }
}
