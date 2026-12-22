# CLAUDE.md

このファイルはリポジトリ内のコードを扱う際に Claude Code (claude.ai/code) へのガイダンスを提供します。

## コマンド

```bash
# 初期セットアップ
./bin/setup

# 開発サーバー起動
bin/rails server

# データベース
bin/rails db:create db:migrate
bin/rails db:seed
bin/rails db:reset          # drop + create + migrate + seed
bin/rails db:migrate:status

# マイグレーション生成
bin/rails generate migration MigrationName

# テスト（Selenium/Chrome を使ったシステムテスト）
bin/rails test:system

# アセット（本番用）
bin/rails assets:precompile
```

## アーキテクチャ

**アプリ:** `RealRpg` — 現実世界のタスクをゲーム化するトラッカー。ユーザーはキャラクターを作成し、4つのステータス（うんどう・かしこさ・けんこう・にんき）で経験値を獲得、チケット（クエスト）をこなし、タウン/ストアのエコノミーに参加する。

**技術スタック:** Rails 7.2、Ruby 3.3.4、Devise認証、HAMLテンプレート、Bootstrap/Sass、jQuery、Sprockets、Active Storage + S3、Kaminariページネーション。開発/テストはSQLite、本番はPostgreSQL（Render）。

### モデル

- **`User`** — Devise認証；キャラクター・ストア・アイテム・管理HTML・タウンを所有
- **`Charactor`** — プレイヤーキャラクター。4つのステータス（level + exp のペア）: motion, knowledge, health, communication
- **`Experience`** — XP値とカテゴリを持つ再利用可能なタスク定義
- **`ExperienceLog`** — キャラクターが経験タスクを完了した記録
- **`Ticket`** — 1回限りのクエストアイテム；キャラクター1体につき最大5枚
- **`CharactorTicket`** — 中間テーブル：キャラクターに割り当てられたチケット
- **`Category`** — インメモリActiveHash（DBテーブルなし）；経験カテゴリを保持
- **`Town`** — パスワード付きのゲームタウン；ユーザーが所有
- **`UserTown`** — 多対多：ユーザーがタウンに参加するための中間テーブル
- **`Store`** — タウン内の店舗（テーマカラー・カテゴリ）
- **`Item`** / **`Stock`** — 店舗アイテムと在庫/価格
- **`ManagedHtml`** / **`ImportHtml`** — ユーザー作成のHTML/JS/CSSページ
- **`YamlToHtml`** — YAMLコンテンツをHTMLに変換
- **`StockScreeningRun`** — 割安株スクリーニング結果(別リポジトリ`finance/stocks`の
  `find_undervalued_stocks.rb`が出力したJSONをアップロードして保存した履歴、詳細は
  `docs/stock_screening.md`)
- **`StockHolding`** — 「購入登録」した銘柄(コードごとに1行、購入価格・購入日時)。
  `StockScreeningRun`とは独立していて、Runをまたいで一貫した購入価格でP/Lを追える

### コントローラー

- `DashboardController` — メインダッシュボード
- `CharactorsController`、`ExperiencesController`、`ExperienceLogsController` — キャラクタープログレッション
- `TicketsController`、`CharactorTicketsController` — クエスト管理
- `ShopsController` — ショップ閲覧
- `store/` 名前空間: `TownsController`、`StoresController`、`ItemsController`、`StocksController`、`DashboardController`
- `htmladmin/` 名前空間: カスタムHTMLコンテンツ管理
- `users/SessionsController` — Deviseセッションのカスタムオーバーライド
- `admin/StockScreeningRunsController` — 割安株スクリーニング結果JSONのアップロード・履歴閲覧
- `admin/StockHoldingsController` — 購入登録した銘柄の一覧・削除

### サービス（`app/services/`）

レベルアップ通知のファクトリーパターン:
- `MessageService` — ファクトリーエントリーポイント
- `LevelMessageService` — レベルアップメッセージ生成
- `ExpMessageService` — XP獲得メッセージ生成

### 重要なパターン

- **トランザクション:** `ExperienceLogsController` はXP一括処理に `ActiveRecord::Base.transaction` を多用
- **Active Hash:** `Category` はインメモリハッシュ（DBテーブルなし）— マイグレーションを生成しないこと
- **HAML:** 全ビューは `.haml`（`.erb` ではない）
- **デプロイ:** `render.yaml` がRender.comの設定；`bin/render-build.sh` がデプロイ時に bundle/assets/migrate を実行

### FXトレードボット(実資金を扱う機能)

`FxBotSetting` / `FxTradeLog` / `GmoCoinApi` / `FxTradeBatchService`(詳細は `docs/fx_trade_bot.md`)。
GMOコインAPIで実際の口座に発注する機能なので、他のゲーム内バッチと違い**実際の金銭的損失が
起こり得る**。このあたりを変更するときは`docs/fx_trade_bot.md`の注意点(時刻前提が未検証、
スワップ費用未考慮等)を必ず読んでから着手すること。

### 冒険者システム

`Adventurer`(1ユーザー1人まで) / `AdventurerEquipment` / `MaterialInventory` /
`AdventurerStageClear` / `AdventurerExpedition` / `EquipmentMaster`(DBテーブル、
`/admin/resources/equipment_master`の汎用CRUDでデプロイ無しに追加可能。見た目(`pixel_grid`、
位置+色のテキストグリッド)は管理者メニュー「装備ドット絵エディタ」
`/admin/equipment_pixel_arts`でクリック編集+リアルタイム描画により編集できる)・
`StageMaster`(ActiveHash)/
`AdventureChallengeService`(詳細は`docs/adventure_system.md`)。データモデルはCharactorや
Town/Storeとは独立したミニゲームで、`User.balance`・`User.credit_point`(銀行返済で貯まる
信用ポイント)を共有するが、コントローラー・ビューは`store/`名前空間の中に置かれている
(店舗経営シミュレーションのサイドバーからアクセス)。冒険者に装備を購入・クラフトさせて
ステージに挑戦し、成功すると報奨金と特別な素材(ステージ固有)を得る。素材を使うとより強い
装備をクラフトできる。装備の購入・クラフトにはbalance・素材に加えてcredit_pointも消費する
(必要量はpower×20)。属性は植物/肉/電子部品の3種(+無属性)で、ステージはphase(フェーズ)を
持ち、フェーズ1(全属性のステージ)を全クリアするとフェーズ2(同属性の強化版)が解禁される
(`Adventurer#phase_unlocked?`、`AdventurerStageClear`で判定)。挑戦(ステージへのディスパッチ)の
成否・報酬はディスパッチ時点で即座に確定・付与されるが、画面に結果が表示されるのは10分後
(`AdventureChallengeService::EXPEDITION_DURATION`、`AdventurerExpedition`で管理)で、それまでは
`Adventurer#expedition_pending?`がtrueになり次の挑戦はできない。1日の挑戦回数自体は永続化せず、
`Adventurer`の`last_challenge_date`/`challenges_today`カウンタのみで1日3回の上限を管理する。
