# 阪大タスク（handai_task_app）

大阪大学の学生向けタスク管理アプリ。KOAN・CLEのカレンダー共有URL（.ics）から課題期限・授業日程を自動取得し、カレンダーで一元管理・ローカルプッシュ通知でリマインドする。iOS / Android / Windows 対応（ローカル実行前提）。

## セットアップ

### 1. 依存パッケージ

```bash
flutter pub get
```

### 2. 機密情報の設定（コードへのハードコード禁止）

| ファイル | 内容 |
|---|---|
| `.env` | `GEMINI_API_KEY`（AI自動振り分け用）、`GOOGLE_CALENDAR_ID`（Google連携用） |
| `credentials.json` | Google Cloud のサービスアカウントJSONキー（ルートに配置済み） |

`.env` はプロジェクト直下にあり、`flutter_dotenv` が起動時に読み込みます（未設定でも起動可。該当機能の利用時にエラーメッセージを表示）。

Googleカレンダー連携を使う場合は、**対象カレンダーを `credentials.json` 内 `client_email` のアドレスに共有**しておく必要があります。

### 3. 実行

```bash
flutter run          # Android / iOS
flutter run -d windows
```

Android は `flutter_local_notifications` 用に desugaring を有効化済み（`android/app/build.gradle.kts`）。

### 4. KOAN / CLE の連携

初回起動時のオンボーディング（またはヘッダーの歯車ボタン）で、各システムの **カレンダー共有URL（.ics）** を登録します。オンボーディング内のボタンからKOAN / CLEをブラウザで直接開けます。「接続テスト」で実際にダウンロード・パースを検証できます。

## 主な機能

- **課題タブ**: CLEの.icsから課題を取得。リスト/カレンダー切替、進捗ステータス管理（永続化）、日付絞り込み
- **授業タブ**: KOANの.icsから授業予定を取得。週/月カレンダー、課題の重ね表示、Google Calendar API統合
- **カレンダー**: ドットではなく課題名・授業名テキストをセルに直接表示（見切れ許容）
- **掲示タブ**: KOAN準拠のカテゴリタブ（すべて/休講/補講/教室変更/連絡事項/その他）、キーワード検索、ブックマーク、既読/未読管理、再通知（スヌーズ）、AI自動振り分け（重要バッジ付与 + プッシュ通知）
- **通知**: `flutter_local_notifications` による実通知。期限前の複数タイミング（プリセット + 任意カスタム間隔）、繰り返し通知（間隔カスタム可）

## ディレクトリ構成

```
lib/
├── main.dart                    # dotenv読込・通知初期化・ProviderScope
├── app.dart
├── core/
│   ├── app_constants.dart       # 外部リンクURL
│   ├── app_theme.dart           # 阪大ブルーのMaterial 3テーマ
│   └── utils.dart               # 日付/期間フォーマット・URL起動
├── models/
│   ├── assignment.dart          # 課題（CLE .ics由来）
│   ├── lecture.dart             # 授業（KOAN .ics由来）・Google予定
│   ├── notice.dart              # 掲示（ブックマーク/既読/重要、JSON永続化）
│   └── settings.dart            # 通知設定（カスタム間隔）・連携設定
├── services/
│   ├── ics_parser_service.dart  # .icsダウンロード + icalendar_parserで解析
│   ├── gemini_service.dart      # Gemini API実呼び出し（キーは.envから）
│   ├── notification_service.dart # flutter_local_notificationsで実予約
│   └── google_calendar_service.dart # Google Calendar API（サービスアカウント）
├── providers/
│   ├── service_providers.dart
│   ├── settings_providers.dart  # 各設定のSharedPreferences永続化
│   ├── assignment_providers.dart # AsyncNotifier（取得+通知再予約）
│   ├── lecture_providers.dart    # AsyncNotifier（授業・Google予定）
│   └── notice_providers.dart     # 掲示の永続管理・検索/絞り込み
├── screens/
│   ├── main_shell.dart          # ヘッダー（再取得/通知/歯車）+ 4タブ
│   ├── onboarding/              # 連携手順 + KOAN/CLE直接アクセスボタン
│   ├── home/ 、assignments/ 、lectures/ 、notices/
└── widgets/                     # カード・設定シート・カレンダーラベル
```

## 実装上の注意

- **掲示データ**: KOANの掲示には公開API・iCalendarフィードが存在しないため、掲示リストはローカル（SharedPreferences）で永続管理し、初回のみサンプルを投入しています。スクレイピング等の取得処理に差し替える場合は `NoticesNotifier.build()` を変更してください。
- **通知の上限**: iOSの保留通知上限(64件)を考慮し、予約は期限が近い順に最大60件までとしています。
- **オンボーディングの再表示**: アプリを再インストールするか、`shared_preferences` の `onboarding_done` を削除してください。
