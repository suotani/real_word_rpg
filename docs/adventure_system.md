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

[ステージ挑戦] Store::StageChallengesController#create → AdventureChallengeService
  → 1冒険者につき1日(Date.current)に挑戦できる回数は合計3回まで(Adventurer::MAX_CHALLENGES_PER_DAY)。
    どのステージに挑戦しても、成否に関わらずAdventurer#challenges_today(当日分のカウンタ)としてカウントする。
    上限に達している場合はArgumentErrorになり、カウンタも増えない
  → 即時判定(セーブ/ロード式)。Adventurer#total_powerとStageMaster#difficultyから成功率を算出し、
    その場でランダムに成功/失敗を決める
  → 成功率 = clamp(50% + (総戦闘力 - 難易度) × 5%, 5%, 95%)
  → 総戦闘力 = 武器power×属性相性(弱点1.5倍/耐性0.5倍/それ以外1.0倍) + 防具power(属性補正なし)
  → 成功時のみ: reward_money_min〜maxのランダム額をUser.balanceに加算、
    ステージ固有のmaterial_keyをmaterial_count_min〜max個MaterialInventoryに加算
  → 失敗時: 何も得られない(装備ロスト等のペナルティなし)
  → 挑戦ログは永続化しない。結果はAdventureChallengeService::Result(stage, success, reward_money,
    material_name, material_count)としてコントローラーに返るのみで、履歴として画面に表示する機能はない

[装備クラフト] Store::AdventurerEquipmentsController#craft → AdventurerEquipment.craft!
  → EquipmentMaster(craftable? = material_keyが設定されている)から選択
  → User.credit_point から credit_point_cost(= power×20)を decrement!(購入と同じ仕組み)
  → MaterialInventory.consume!でmaterial_count分の特別な素材を消費
  → 加えて、下位装備(required_equipment_key)の所持個体を1つ検索し、無ければArgumentError。
    見つかった場合はdestroy!で消費する(武器は同属性の下位武器、防具には属性が無いため3種共通で鉄の鎧を要求)
  → AdventurerEquipment を1件create!(購入と同様、equipped: false)
```

## 属性(element)

武器のみ属性を持つ(`fire`/`water`/`thunder`/`ice`/`none`の5種)。防具は属性なし(power固定)。

ステージはそれぞれ `weak_element`(弱点、武器のelementが一致すると1.5倍)・`resist_element`(耐性、一致すると0.5倍)を持つ。モンハン風に、弱点属性の武器を選んで挑むとより成功しやすくなる。

## マスタデータ(ActiveHash、DBテーブルなし)

`Category`・`CreditBenefit`と同じパターンで、コードに固定データを持つ。管理者が画面から追加することはできない(増やす場合はコード変更・デプロイが必要)。

- `EquipmentMaster`(`app/models/equipment_master.rb`): 武器8種・防具7種。購入専用(`price`あり)とクラフト専用
  (`material_key`/`material_count`に加えて`required_equipment_key`=下位装備の消費も必要)が混在
- `StageMaster`(`app/models/stage_master.rb`): 3ステージ(浅瀬の洞窟・乾いた荒野・雷鳴の山)。難易度・弱点/耐性属性・報酬レンジ・ドロップ素材を持つ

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
  end
end
```

## 今後の拡張候補(未実装)

- 冒険者自身のレベリング(現状は装備の強さのみが戦闘力を決める)
- 氷・無属性のクラフト素材・装備(現在の3ステージでは水・火・雷のクラフト装備のみ用意)
- 装備破損・冒険者の負傷などの失敗ペナルティ
- ステージ・装備マスタのDB管理化(現在はActiveHashでコード固定)
