# 阪大タスク（handai_task_app）

大阪大学の学生向けタスク管理アプリ。大学が学外からの .ics カレンダー配信を遮断したため、
**WebViewログイン + HTMLスクレイピング**方式でKOAN（授業・掲示）とCLE（課題）のデータを取得する。
課題期限のローカルプッシュ通知、AI自動振り分け、Googleカレンダー統合（OAuth）に対応。

## アーキテクチャ概要

1. ユーザーがアプリ内WebView（`flutter_inappwebview`）でKOAN/CLEにログイン（統合認証・MFAを自身で通過）
2. ログイン完了を検知し、`CookieManager`からセッションCookieを取得 → `flutter_secure_storage`で暗号化保存
3. 以降は `http` でCookie付きGET → `html`パッケージでDOMパース → モデル化
4. セッション切れ（統合認証へリダイレクト）を検知したら再ログインを促す

## セットアップ

```bash
flutter pub get
```

`.env`（プロジェクト直下・gitignore済み）に Gemini APIキーを設定:

```
GEMINI_API_KEY=あなたのキー
```

実行:

```bash
flutter run            # Android / iOS
```

Android は `flutter_local_notifications` 用の desugaring と通知権限を設定済み。

### Googleカレンダー連携（OAuth）

サービスアカウント方式は廃止し、`google_sign_in` によるOAuth 2.0に変更。
初回連携時にGoogleの同意画面が出ます。事前にGoogle Cloudでの OAuth クライアントID登録が必要:

- Android: パッケージ名 `com.example.handai_task_app` と署名SHA-1を登録
- iOS: `ios/Runner/Info.plist` に REVERSED_CLIENT_ID のURLスキームを追加

## ⚠️ 実装上の重要な注意

### スクレイピングのセレクタは「仮実装」
KOAN/CLEの実際のHTML構造（DOM）が不明なため、パース処理は仮のCSSセレクタです。
実DOMが判明したら、以下の**マーカーで囲まれたメソッドのセレクタのみ**修正すれば動きます:

- `services/koan_scraper_service.dart` → `_parseLectures` / `_parseNotices`
- `services/cle_scraper_service.dart` → `_parseAssignments`

セレクタが未対応で0件のときは、UI確認用のサンプルデータを返します（対応完了後は各`_sample*`を削除可）。

### 「1年前の課題」バグ対策
CLE/KOANは年が省略された日付（例「07/15 23:59」）を返すことが多く、これが誤って前年扱いされるのが原因。
`services/scrape_utils.dart` の `ScrapeDateParser.completeYear()` で、常に現在日を基準に妥当な年を補完し、
さらに `cle_scraper_service` 側で180日以上前の課題を除外して二重に防いでいます（テストあり）。

### プラットフォーム対応
- `flutter_inappwebview` は **Android / iOS / macOS 対応。Windowsは非対応**。
- `google_sign_in` も Windows はデスクトップ非対応。
- そのため **Windowsでは WebViewログイン と Google連携が動作しません**。通知・UI・手動データは動作します。
  Windowsを主対象にする場合は、`webview_windows` 等への差し替えが別途必要です。

## ディレクトリ構成

```
lib/
├── main.dart / app.dart
├── core/            app_constants(URL) / app_theme / utils
├── models/          assignment / lecture / notice(12カテゴリ+フラグ) / settings
├── services/
│   ├── session_manager.dart        # Cookie暗号化永続化
│   ├── scrape_utils.dart           # 年補完付き日付パーサ
│   ├── koan_scraper_service.dart   # 授業・掲示スクレイピング
│   ├── cle_scraper_service.dart    # 課題スクレイピング
│   ├── gemini_service.dart         # AI自動振り分け（gemini-2.5-flash）
│   ├── google_calendar_service.dart# OAuth連携
│   └── notification_service.dart   # ローカル通知
├── providers/       service / session(接続状態) / settings / assignment / lecture / notice
├── screens/
│   ├── onboarding/  紹介 + KOAN/CLEログイン + Google連携の導線
│   ├── auth/        webview_login_screen.dart（WebViewログイン）
│   ├── home/ assignments/ lectures/ notices/
└── widgets/         assignment_card(科目名バッジ) / calendar_event_labels(白抜き) / 各種シート
```

## 主な機能

- **課題**: リスト/カレンダー切替、科目名バッジ表示、進捗ステータス（永続化）、CLE評価、締切通知
- **授業**: 週/月カレンダー、授業名テキスト直接表示（白抜き・高コントラスト）、課題重ね表示トグル、シラバスボタン
- **掲示**: KOAN準拠の12タブ（重要/授業/個別連絡/教務/副専攻副プログラム/教職/奨学支援/キャリア支援/学生生活/留学生向け/海外留学/その他）。「重要」はAI判定+ブックマークの統合タブ。検索・既読/未読・ブックマーク対応（再通知機能は廃止）
- **通知**: 課題期限の複数タイミング（プリセット+カスタム間隔）、繰り返し通知

## 状態管理

Riverpod（`Notifier` / `AsyncNotifier` / `StateProvider`）を使用。
`riverpod_annotation` は使わず、`build_runner`のコード生成なしで即ビルドできる構成にしています。
接続状態（`connectionProvider`）を各データNotifierが watch しており、ログイン成功で自動的に再取得されます。
