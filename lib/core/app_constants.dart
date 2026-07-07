/// アプリ全体で使う定数
class AppConstants {
  AppConstants._();

  static const appName = '阪大タスク';

  // 外部リンク
  static const myHandaiUrl = 'https://my.osaka-u.ac.jp/';
  static const ouMailUrl = 'https://outlook.office.com/mail/';
  static const koanUrl = 'https://koan.osaka-u.ac.jp/';
  static const cleUrl = 'https://www.cle.osaka-u.ac.jp/';

  // ------------------------------------------------------------------
  // スクレイピング対象URL（実際のパスは要確認。ログイン導線として使用）
  // ------------------------------------------------------------------

  /// KOANのログイン開始URL（統合認証にリダイレクトされる）
  static const koanLoginUrl = 'https://koan.osaka-u.ac.jp/';

  /// CLEのログイン開始URL
  static const cleLoginUrl = 'https://www.cle.osaka-u.ac.jp/';

  /// KOAN 授業スケジュール（時間割）ページ ※要セレクタ調整
  static const koanScheduleUrl =
      'https://koan.osaka-u.ac.jp/campusweb/campussquare.do?_flowId=SC_002';

  /// KOAN 掲示一覧ページ ※要セレクタ調整
  static const koanNoticeUrl =
      'https://koan.osaka-u.ac.jp/campusweb/campussquare.do?_flowId=KJW0001000-flow';

  /// CLE 課題（カレンダー/ダッシュボード）ページ ※要セレクタ調整
  static const cleAssignmentUrl =
      'https://www.cle.osaka-u.ac.jp/ultra/calendar';

  /// KOANシラバス検索
  static const koanSyllabusUrl =
      'https://koan.osaka-u.ac.jp/campusweb/campussquare.do?_flowId=SYW0001000-flow';

  /// ログイン成功と見なすURLの判定に使うホスト。
  /// 統合認証(idp)からサービス本体ドメインへ戻ってきたら成功とみなす。
  static const idpHostFragment = 'idp'; // 統合認証(Shibboleth)ホストの目印
}
