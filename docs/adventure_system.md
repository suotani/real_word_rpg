# 冒険者システム

Charactor（現実タスク管理用キャラ）とは無関係の、装備・ステージ挑戦・クラフトのミニゲーム。
データモデル(`Adventurer`等)はTown/Storeに紐付かず独立しているが、画面・ルーティングは
店舗経営シミュレーション(`store/`名前空間)の中に置かれている。通貨は `User.balance` を
店舗経済と共有する。

## 概要

ユーザーは「冒険者」(`Adventurer`)を迎え、装備(`EquipmentMaster`)を購入・クラフトして装備させ、ステージ(`StageMaster`)に挑戦させる。成功すると報奨金(`User.balance`)と、ステージ固有の特別な素材(`MaterialInventory`)を入手できる。特別な素材を使うと、より強い装備をクラフトできる。

装備の購入・クラフトには、`User.balance`・特別な素材に加えて**信用ポイント**(`User.credit_point`、
`docs/store_economy_system.md`の銀行返済で貯まるポイントと同一)も消費する。必要ポイント数は
`power × EquipmentMaster::CREDIT_POINT_COST_MULTIPLIER(=20)`(`EquipmentMaster#credit_point_cost`、
160〜700pt)で、強い装備ほど多く必要になる。単純に`power`と同値(8〜35pt)にすると、信用ポイント
特典(借入上限上昇、1,000pt)に対して桁違いに安く実質ノーコストになってしまうため、経済的に
意味のある負荷になるよう20倍している。

## 経済フロー

```
[冒険者を迎える] Store::AdventurersController#create
  → Adventurer を1件作成(他ユーザーのstore経済・Charactorとは無関係)。1ユーザー1人まで
    (user_idに一意制約。既にいる場合はnew/create/indexいずれも既存の冒険者にリダイレクトする)

[装備購入] Store::AdventurerEquipmentsController#purchase → AdventurerEquipment.purchase!
  → EquipmentMaster(purchasable? = priceが設定されている)から選択
  → User.balance から price を deduct!
  → User.credit_point から credit_point_cost(= power×20、強い装備ほど多く必要)を decrement!
  → AdventurerEquipment を1件create!(equipped: false)

[装備する] Store::AdventurerEquipmentsController#equip → AdventurerEquipment#equip!
  → 同じslot(weapon/armor)の他の所持装備のequippedをfalseに戻し、選んだものだけequipped: trueにする
  → 1冒険者につき武器1つ・防具1つまで同時装備可能(スロットごとに1つ)

[ステージ挑戦(探索のディスパッチ)] Store::StageChallengesController#create → AdventureChallengeService
  → 挑戦先ステージのphaseがAdventurer#phase_unlocked?でfalseの場合はArgumentError(フェーズ解禁は後述)
  → 1冒険者につき1日(Date.current)に挑戦できる回数は合計3回まで(Adventurer::MAX_CHALLENGES_PER_DAY)。
    どのステージに挑戦しても、成否に関わらずAdventurer#challenges_today(当日分のカウンタ)としてカウントする。
    上限に達している場合はArgumentErrorになり、カウンタも増えない
  → Adventurer#expedition_pending?がtrueの場合(前回の探索の結果がまだ画面に表示されていない間)は
    ArgumentError。1冒険者につき同時に1件の探索しか進行できない(後述)
  → 成否・報酬はこの時点で即座に確定・付与する(即時判定、セーブ/ロード式)。
    Adventurer#total_powerとStageMaster#difficultyから成功率を算出し、その場でランダムに成功/失敗を決める
  → 成功率 = clamp(50% + (総戦闘力 - 難易度) × 5%, 5%, 95%)
  → 総戦闘力 = 武器power×属性相性(弱点1.5倍/耐性0.5倍/それ以外1.0倍) + 防具power(属性補正なし)
  → 成功時のみ: reward_money_min〜maxのランダム額をUser.balanceに加算、
    ステージ固有のmaterial_keyをmaterial_count_min〜max個MaterialInventoryに加算、
    かつAdventurerStageClearに(adventurer, stage_key)を初回のみ記録(フェーズ解禁の判定に使う)
  → 失敗時: 何も得られない(装備ロスト等のペナルティなし)
  → 上記の結果をAdventurerExpeditionに(dispatched_at: 今, resolves_at: 今 + 10分)として記録する。
    コントローラーは結果の中身を一切見せず、「探索に向かわせました。10分後に結果が分かります」とだけ
    表示する(「クリック一つで勝敗が決まる」感を減らすための演出で、経済的な処理自体はディスパッチ
    時点で完了している)
  → resolves_atを過ぎるまでAdventurer#expedition_pending?がtrueになり、次の探索(どのステージでも)には
    出せない。画面(`store/adventurers/show`)はresolves_atを過ぎるまで「探索中...あとN分」を表示し、
    過ぎると初めて成否・報酬をその画面で明かす(表示は見る度に再計算するだけで、新たなDB書き込みは
    発生しない)
  → 直近1件だけでなく過去の全探索結果は`store/adventurer_expeditions#index`
    (`/store/adventurers/:adventurer_id/expeditions`)で確認できる。adventurers#showの
    「探索結果を見る」ボタン、および探索中/結果カード内の「過去の探索結果を見る」リンクから遷移する。
    一覧側もresolves_atを過ぎていない行は結果を明かさず「結果判明まであとN分」とだけ表示する

[装備クラフト] Store::AdventurerEquipmentsController#craft → AdventurerEquipment.craft!
  → EquipmentMaster(craftable? = material_keyが設定されている)から選択
  → User.credit_point から credit_point_cost(= power×20)を decrement!(購入と同じ仕組み)
  → MaterialInventory.consume!でmaterial_count分の特別な素材を消費
  → 加えて、下位装備(required_equipment_key)の所持個体を1つ検索し、無ければArgumentError。
    見つかった場合はdestroy!で消費する(武器は同属性の下位武器、防具には属性が無いため3種共通で鉄の鎧を要求)
  → AdventurerEquipment を1件create!(購入と同様、equipped: false)
```

`store/adventurer_equipments#index`の画面は武器/防具をBootstrapのタブ(`data-bs-toggle="tab"`)で
切り替える構成になっている(以前は縦に並べていたが、防具セクションに気づかれにくかったため変更)。
これを機に、`store/`レイアウトの`bootstrap.bundle.min.js`に付けていた`integrity`属性が実際の配信
内容と一致しておらず、ブラウザがSRI検証で読み込みをサイレントに拒否していた(=Bootstrap製のJS
コンポーネントが`store/`以下のどのページでも一切動いていなかった)バグも修正した
(正しいsha384ハッシュに差し替え)。

## 属性(element)

武器・防具とも属性を持つ(`plant`(植物)/`meat`(肉)/`electronic`(電子部品)/`none`(無)の4種)。
店舗経済の商品カテゴリ(食材・工作材料等)にちなんだ属性で、`docs/store_economy_system.md`の
`ItemCategory`とは別物(ActiveHashの固定データで、店舗側の可変なカテゴリCSVとは連動しない)。

「ベース素材(金属・木材・布)」という区分は装備名のフレーバーに留め、データ上は専用の列を
持たない。tier1(購入、`element: 'none'`)を`required_equipment_key`として消費し、属性素材
(`material_key`、ステージ報酬)を加えてクラフトするとtier2(属性付き)になる、という既存の
クラフト機構だけで表現している。

ステージはそれぞれ `weak_element`(弱点、武器のelementが一致すると1.5倍)・`resist_element`(耐性、一致すると0.5倍)を持つ。モンハン風に、弱点属性の武器を選んで挑むとより成功しやすくなる(防具の属性は戦闘計算に影響しない、`Adventurer#total_power`参照)。

## フェーズ(phase)とステージ解禁

ステージは`phase`を持ち、フェーズ1は植物/肉/電子部品の3属性すべてを含む3ステージ、フェーズ2は
同じ3属性のより高難易度・高報酬・上位の属性素材版3ステージ、という構成。フェーズN(N>=2)は
フェーズN-1の全ステージをクリア済みでないと挑戦できない。

- `Adventurer#phase_unlocked?(phase)` — phase 1は常にtrue。phase Nは
  `StageMaster.where(phase: phase - 1)`の全`key`が`AdventurerStageClear`に存在する場合のみtrue
- `AdventurerStageClear`(DBテーブル) — ステージ初成功時に`AdventureChallengeService`が
  `find_or_create_by!`で記録する(adventurer_id, stage_key)の一意テーブル。挑戦の成否自体は
  永続化しないが、「初めて成功したか」だけはフェーズ解禁の判定用に残す
- 画面(`store/adventurers/show`)はフェーズごとにステージをグルーピング表示し、未解禁フェーズは
  🔒表示・挑戦ボタン無効化にする

## マスタデータ

### EquipmentMaster(DBテーブル管理)

武器11種・防具10種。購入専用(`price`あり、tier1)とクラフト専用(`material_key`/`material_count`に
加えて`required_equipment_key`=下位装備の消費も必要、tier2・tier3)が混在。`tier`(1〜3)は
`purchasable?`/`required_equipment_key`の有無から機械的に導出もできるが、画面にそのまま出す表記として
各レコードに持たせている(`#tier_label`)。

もともとActiveHash(コード固定、デプロイ無しに追加できない)だったが、装備の追加頻度が増えたため
DBテーブルに移行した。**`/admin/resources/equipment_master`(既存の汎用CRUD、`EmployeeType`と同じ
仕組み)からデプロイ無しに新しい装備を追加でき、見た目(`pixel_grid`)も管理者メニュー
「装備ドット絵エディタ」(後述)でデプロイ無しに編集できる。**

```
key                     string   - 外部参照用の一意キー(AdventurerEquipment#equipment_key等が参照)
name                    string
slot                    string   - 'weapon' / 'armor'
element                 string   default: 'none'  - 'plant'/'meat'/'electronic'/'none'
pixel_grid              text     - ドット絵のグリッド(改行区切りの文字列、後述)
custom_palette          json     default: {}  - カスタムスロット('1'〜'6')の色の割り当て(後述)
tier                    integer  - 1〜3
power                   integer
price                   integer  optional  - 購入可能な装備のみ
material_key            string   optional  - クラフト専用装備のみ
material_count          integer  optional  - クラフト専用装備のみ
required_equipment_key  string   optional  - クラフトで消費する下位装備のkey
```

- `key`に一意制約。`slot`/`element`/`tier`はバリデーションで既知の値のみ許可、`pixel_grid`は
  presence(空では保存できない)のみ検証
  (管理画面のただのテキスト入力でも誤入力に気付けるようにするため)
- `material_key`/`material_count`はどちらも指定するかどちらも空にする必要がある(`validate`)
- `required_equipment_key`を指定する場合、同じテーブル内に該当する`key`が実在する必要がある(`validate`)
- `.seed_defaults!` — `SEED_DATA`(コード上の初期データ、21件)を`key`基準でupsertする。
  `rake equipment_masters:seed`から呼ばれる他、テストスイート起動時にも
  (`EquipmentMaster.count.zero?`なら)呼ばれる(`spec/rails_helper.rb`)。多くのspecが
  `wooden_sword`等の固定キーを前提に書かれているため

### 見た目(ドット絵)

画像ファイル・SVGは使わず、位置(座標)と色のテキストグリッドをCSSの`box-shadow`に変換して描く
(`design/pixel_art_preview.html`で検証済みの方式)。`pixel_grid`(text、改行区切りの文字列)として
**各レコードが自分のドット絵を直接持つ**(以前はshapeキー経由で共有していたが、レコードごとに
自由に編集できるよう廃止した)。

- `pixel_grid`: 1行1マス分の文字列を改行で連結したもの。記号の意味:
  `'.'`=空、`'F'`=塗り色(属性で変わる)、`'O'`=輪郭、`'A'`=ガード/ベルト等の差し色、`'H'`=柄・持ち手、
  `'W'`=切っ先のハイライト、`'1'`〜`'6'`=カスタムスロット(後述)。F以外は固定色
- `EquipmentMaster::ELEMENT_COLORS` / `PIXEL_ART_BASE_PALETTE`: 記号→実際の色(16進)の対応表(コード固定)
- `custom_palette`(json列、デフォルト`{}`): レコードごとに自由な色を割り当てられるカスタムスロット
  `'1'`〜`'6'`の色(例: `{"1" => "#ff00aa"}`)。固定パレット(O/A/H/W)だけでは色数が足りない場合に使う。
  キーは`/\A[1-6]\z/`、値は`#RRGGBB`形式であることをバリデーションで強制する
  (`EquipmentMaster::CUSTOM_PALETTE_DEFAULTS`が未設定時のエディタ初期表示色)
- `#effective_palette` — `PIXEL_ART_BASE_PALETTE` + `{'F' => そのレコードのelementの色}` +
  `custom_palette`を合成した、実際に使う記号→色の対応表
- `EquipmentMaster::PIXEL_ART_TEMPLATES`: エディタの「テンプレートから始める」用の下絵
  (`'sword'`/`'greatsword'`/`'axe'`/`'spear'`/`'robe'`/`'armor'`/`'blank'`)。SEED_DATAの初期値としても
  使うが、保存後はレコードごとに独立した`pixel_grid`になる(テンプレート自体はレコードが参照し続けない)
- `#pixel_grid_lines` — `pixel_grid`を改行で分割した配列
- `#pixel_box_shadow(pixel_size:)` — `pixel_grid_lines`と`effective_palette`からbox-shadowの値を生成する
- `#sprite_cols` / `#sprite_rows` — 表示用のグリッドサイズ(`pixel_grid_lines`から算出。現状は全レコードで16×16)
- 表示側は`app/views/store/adventurer_equipments/_sprite.html.haml`(共通パーツ)と
  `app/assets/stylesheets/adventurer_equipment_sprite.css`(`.equipment-sprite`等のスタイル)で完結する。
  データ量は装備1つあたり数百バイト〜3KB程度(塗りピクセル数に比例)で、画像アセット管理は不要

#### 編集ツール: 装備ドット絵エディタ

管理者メニュー「装備ドット絵エディタ」(`/admin/equipment_pixel_arts`、
`Admin::EquipmentPixelArtsController`)から、クリック/ドラッグで塗れる簡易エディタ+
リアルタイム描画でデプロイ無しに`pixel_grid`・`custom_palette`を編集できる。名前・価格・属性など
見た目以外の属性は引き続き既存の汎用CRUD(`/admin/resources/equipment_master`)で編集する。

- 一覧(`index`): 全装備のサムネイル一覧 + 編集リンク
- 編集(`edit`/`update`): キャンバス(16×16のクリック可能なマス目、JSで直接DOM操作)・固定パレット
  (`.`/`F`/`O`/`A`/`H`/`W`、`F`はそのレコードの`element`の色で表示)・カスタムカラー(`1`〜`6`、
  `<input type="color">`のピッカーで任意の色を選べる自由枠。色を変えると、その記号で既に塗って
  あるマス全てがその場で塗り替わる)・テンプレート選択・生のテキスト編集(貼り付け用、グリッドと
  双方向同期)の編集手段を備える。保存は通常のPATCHフォーム送信(JS側の編集はすべてクライアント内で
  完結し、保存ボタンを押すまでDBには触れない)
- クライアント側ロジックは`app/assets/javascripts/admin_equipment_pixel_art_editor.js`
  (`#pixel-grid-canvas`の`data-*`属性からグリッド・パレット・テンプレートをJSON経由で受け取る。
  サーバー側で値をHTML属性としてエスケープするため、埋め込みXSSの心配がない。`custom_palette`は
  隠しフィールド(JSON文字列)で送信し、コントローラー側で`JSON.parse`してから保存する)
- スタイルは`app/assets/stylesheets/admin_equipment_pixel_art_editor.css`

### StageMaster(ActiveHash、DBテーブルなし)

`Category`・`CreditBenefit`と同じパターンで、コードに固定データを持つ(`app/models/stage_master.rb`)。
6ステージ(phase1: 浅瀬の洞窟・乾いた荒野・雷鳴の山、phase2: 深緑の密林・棘の遺跡・廃棄工場跡)。
phase・難易度・弱点/耐性属性・報酬レンジ・ドロップ素材を持つ。EquipmentMasterとは異なり、現時点では
テーブル管理への移行は行っていない(ステージ追加の頻度がEquipmentMasterほど高くないため)。

## データモデル(DBテーブル)

### Adventurer（冒険者）

```
user_id             integer  - 所有者(一意制約あり、1ユーザー1人まで)
name                string   - 冒険者の名前
last_challenge_date date     optional  - 最後に挑戦した日付
challenges_today     integer  default: 0  - last_challenge_date当日分の挑戦回数
```

- `has_many :adventurer_equipments`
- `validates :user_id, uniqueness: true`
- `#equipped(slot)` — 指定slotで現在equipped: trueの装備を返す
- `#total_power(stage)` — 指定ステージに対する総戦闘力(属性相性込み)を返す
- `MAX_CHALLENGES_PER_DAY = 3` — 1日に挑戦できる回数の上限(どのステージでも合計)
- `#challenges_today_count` / `#challenges_remaining_today` — 本日の挑戦回数・残り回数
  (`last_challenge_date`が今日でなければ0扱い。挑戦履歴テーブルは持たず、この2カラムだけで管理する)
- `#record_challenge!` — 挑戦1回分を記録する(日付が変わっていれば`challenges_today`を1にリセット)

### AdventurerEquipment（所持装備の個体）

```
adventurer_id  integer
equipment_key  string   - EquipmentMaster#keyに対応
slot           string   - 'weapon' / 'armor'(create時にEquipmentMasterから転記)
equipped       boolean  default: false
```

- `[adventurer_id, slot]` に `where: "equipped = true"` の一意制約あり(DBレベルでも同スロット二重装備を防止)
- `.purchase!(adventurer, equipment_key)` / `.craft!(adventurer, equipment_key)` — クラスメソッド
- `#equip!` — 装備する(同slotの他の装備は自動的に外れる)

### MaterialInventory（特別な素材の所持数）

```
user_id       integer
material_key  string   - ステージ固有の素材キー
quantity      integer  default: 0
```

- `[user_id, material_key]` に一意制約あり
- `.add!(user, material_key, count)` / `.consume!(user, material_key, count)`（不足時はArgumentError）

### AdventurerStageClear（ステージの初回クリア記録）

```
adventurer_id  integer
stage_key      string   - StageMaster#keyに対応
```

- `[adventurer_id, stage_key]` に一意制約あり(2回目以降の成功ではレコードが増えない)
- フェーズ解禁(`Adventurer#phase_unlocked?`)の判定専用。挑戦の成否・報酬額等は持たない
- `AdventureChallengeService`がステージ成功時に`find_or_create_by!`で作成する

### AdventurerExpedition（探索1回分。結果を「10分後に明かす」ための記録）

```
adventurer_id   integer
stage_key       string    - StageMaster#keyに対応
success         boolean
reward_money    integer   default: 0
material_key    string    optional  - 成功時のみ。StageMaster#material_keyに対応
material_count  integer   optional  - 成功時のみ
dispatched_at   datetime  - 挑戦(ディスパッチ)した時刻
resolves_at     datetime  - dispatched_at + 10分(AdventureChallengeService::EXPEDITION_DURATION)。
                            この時刻を過ぎるまで画面には結果を表示しない
```

- `has_many :adventurer_expeditions`(Adventurer側)
- `#pending?` — `resolves_at > Time.current`。trueの間は結果非公開・次の探索不可
- `#stage` / `#material_name` — 表示用にStageMasterを引き直す(成否・報酬額自体は保存済みの値を使う)
- `Adventurer#current_expedition` — 最新(`dispatched_at`降順)の1件を返す
- `Adventurer#expedition_pending?` — `current_expedition&.pending? || false`

## ルーティング

`store/`名前空間の中に配置(店舗経営シミュレーションのサイドバー「その他」→「冒険者」からアクセス)。

```ruby
namespace :store do
  resources :adventurers, only: [:index, :new, :create, :show] do
    resources :adventurer_equipments, only: [:index], path: 'equipments' do
      collection do
        post :purchase
        post :craft
      end
      post :equip, on: :member
    end
    resources :stage_challenges, only: [:create]
    resources :adventurer_expeditions, only: [:index], path: 'expeditions'
  end
end
```

## 既存プレイヤーの移行(バックフィル)

フェーズ解禁の仕組み(`AdventurerStageClear`)導入前に遊んでいたプレイヤーのステージクリア実績は
どこにも記録されていなかった。`MaterialInventory`の行は`MaterialInventory.add!`でしか作られず、
呼び出し元はステージ成功時のみのため、「ある`material_key`の行が存在する」=「そのmaterial_keyを
落とすステージに一度は成功したことがある」と正確に同値になる(数量を使い切って0になっていても
行自体は残るため)。これを利用した一回限りのバックフィルタスクが
`rake adventurer_stage_clears:backfill_from_material_inventories`(`DRY_RUN=1`で確認可能)。

## 今後の拡張候補(未実装)

- 冒険者自身のレベリング(現状は装備の強さのみが戦闘力を決める)
- フェーズ3以降の追加(現状はphase1・phase2のみ)
- 装備破損・冒険者の負傷などの失敗ペナルティ
- ステージマスタのDB管理化(現在はActiveHashでコード固定。装備マスタは移行済み)
- ターン制など、挑戦そのものにプレイヤーの選択を挟む仕組み(現状は「10分待つ」という時間的な
  間はあるが、挑戦内容自体は即時のクリック一つで決まる)
