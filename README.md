# 阪大タスク（handai_task_app）

大阪大学の学生向けタスク管理アプリ。KOAN・CLE・掲示・授業日程をカレンダーで一元管理し、課題の期限をプッシュ通知で受け取ることを目的としたローカル専用ネイティブアプリ（Flutter + Riverpod）。

## セットアップ

```bash
flutter pub get
flutter run
```

初回起動時はオンボーディングが表示されます。オンボーディングをもう一度見たい場合はアプリを再インストールしてください（`shared_preferences` の `onboarding_done` フラグで管理）。

## ディレクトリ構成

```
lib/
├── main.dart                    # エントリポイント（intl初期化・ProviderScope）
├── app.dart                     # MaterialApp・テーマ・オンボーディング分岐
├── core/
│   ├── app_constants.dart       # 外部リンクURLなどの定数
│   ├── app_theme.dart           # 阪大ブルーのMaterial 3テーマ
│   └── utils.dart               # 日付フォーマット・カウントダウン・URL起動
├── models/
│   ├── assignment.dart          # 課題・ステータス・添付ファイル
│   ├── lecture.dart             # 授業（時間割）・Googleカレンダー予定
│   ├── notice.dart              # 掲示・カテゴリ
│   └── settings.dart            # 通知設定・連携設定
├── services/
│   ├── mock_data.dart           # 今日基準で生成されるモックデータ
│   ├── gemini_service.dart      # Gemini API（モック）: 掲示の重要度判定
│   └── notification_service.dart # ローカル通知（モック）: 通知予約
├── providers/
│   ├── settings_providers.dart  # 通知・連携・オンボーディング・タブ・時計
│   ├── assignment_providers.dart
│   ├── lecture_providers.dart
│   └── notice_providers.dart
├── screens/
│   ├── main_shell.dart          # 共通レイアウト（ヘッダー+4タブナビ）
│   ├── onboarding/onboarding_screen.dart
│   ├── home/home_screen.dart    # 今日の課題・授業、カウントダウン、外部リンク
│   ├── assignments/
│   │   ├── assignments_screen.dart        # リスト/カレンダー切替
│   │   ├── assignment_detail_screen.dart  # ステータス・評価・添付
│   │   └── attachments_screen.dart        # CLE添付ファイル一元管理
│   ├── lectures/
│   │   ├── lectures_screen.dart           # 週/月カレンダー・Google統合
│   │   └── lecture_detail_screen.dart     # シラバスボタン
│   └── notices/notices_screen.dart        # 掲示リスト・AI振り分け
└── widgets/
    ├── assignment_card.dart
    ├── lecture_tile.dart
    ├── section_header.dart
    ├── notification_settings_sheet.dart   # 通知タイミング設定
    └── link_settings_sheet.dart           # KOAN/CLE連携設定
```

## モック実装になっている箇所（本番化のポイント）

| 箇所 | 現状 | 本番化 |
|---|---|---|
| KOAN/CLEデータ取得 | `MockData`（今日基準で自動生成） | スクレイピング / iCal取得処理に差し替え |
| Gemini API | `GeminiService`（キーワードマッチ + 1.5秒待機） | `http`を追加し `generateContent` を呼ぶ（コード内にコメントあり） |
| プッシュ通知 | `NotificationService`（debugPrint） | `flutter_local_notifications` の `zonedSchedule` に差し替え（Androidはdesugaring設定が必要） |
| Googleカレンダー | サンプル予定の統合表示 | Google Calendar API + OAuth |
| 添付ダウンロード | SnackBar表示のみ | 実ファイルダウンロード |

## 状態管理

Riverpod（`NotifierProvider` / `StateProvider` / `StreamProvider`）を使用。カウントダウンは `clockProvider`（1秒周期のStream）で駆動。
