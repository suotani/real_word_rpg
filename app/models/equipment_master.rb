# 冒険者の装備マスタ(ActiveHash、DBテーブルなし。Categoryと同じパターン)。
# slot: 'weapon'(武器、elementを持つ) / 'armor'(防具、elementを持つ)
# price: 購入可能な装備はここに価格(円、User.balanceで購入)。クラフト専用装備はnil
# material_key / material_count: クラフトに必要な特別な素材(MaterialInventory)。購入専用装備はnil
# required_equipment_key: クラフトの素材として追加で消費する下位装備(AdventurerEquipmentの個体を1つ破壊する)。
#   特別な素材と合わせて両方が必要。購入専用装備はnil
#
# 属性(element)は店舗経済の商品カテゴリ(食材・工作材料等)にちなみ、植物/肉/電子部品の3種(+無属性)。
# 「ベース素材(金属・木材・布)」は装備名のフレーバーに留め、データ上は専用の列を持たない。
# tier1(購入、無属性)をrequired_equipment_keyとして消費し、属性素材(material_key、ステージ報酬)を
# 加えてクラフトするとtier2の属性付き装備になる、という既存のクラフト機構だけで表現する。
#
# tier: 表示用の段階(1〜3)。purchasable?/craftable?/required_equipment_keyの組み合わせから
#   機械的に導出もできるが、画面にそのまま出す表記として持たせておく。
#   tier1=購入可能な無属性のベース、tier2=tier1+属性素材でクラフト、tier3=tier2+フェーズ2の属性素材でクラフト
class EquipmentMaster < ActiveHash::Base
  SLOTS = %w[weapon armor].freeze

  # 信用ポイントコスト = power × この係数。power単体(8〜50)だと信用ポイント特典
  # (例: 借入上限上昇1,000pt)に対して桁違いに安く、実質無視できる額になってしまうため、
  # 装備の強さに応じて経済的に意味のある負荷になるよう倍率をかける
  CREDIT_POINT_COST_MULTIPLIER = 20

  ELEMENTS = {
    'plant'      => '植物',
    'meat'       => '肉',
    'electronic' => '電子部品',
    'none'       => '無'
  }.freeze

  self.data = [
    # --- 武器 tier1(購入可能、無属性のベース装備) ---
    { id: 1, key: 'wooden_sword',  name: '木の剣',     slot: 'weapon', element: 'none', power: 10, price: 300, tier: 1 },
    { id: 2, key: 'flame_sword',   name: '蔦纏いの剣', slot: 'weapon', element: 'plant',      power: 18, price: 1200, tier: 1 },
    { id: 3, key: 'aqua_sword',    name: '牙裂きの剣', slot: 'weapon', element: 'meat',       power: 18, price: 1200, tier: 1 },
    { id: 4, key: 'thunder_sword', name: '電磁の剣',   slot: 'weapon', element: 'electronic', power: 18, price: 1200, tier: 1 },
    { id: 5, key: 'ice_sword',     name: '鋼の剣',     slot: 'weapon', element: 'none',       power: 18, price: 1200, tier: 1 },
    # --- 武器 tier2(クラフト専用、属性素材+tier1の下位武器が必要) ---
    { id: 6, key: 'deep_spear',      name: '牙砕きの大槍',     slot: 'weapon', element: 'meat',       power: 35, price: nil, tier: 2,
      material_key: 'deep_scale',      material_count: 5, required_equipment_key: 'aqua_sword' },
    { id: 7, key: 'scorching_blade', name: '蔦穿ちの大剣',     slot: 'weapon', element: 'plant',      power: 35, price: nil, tier: 2,
      material_key: 'scorching_shard', material_count: 5, required_equipment_key: 'flame_sword' },
    { id: 8, key: 'thunder_axe',     name: '電磁の両手斧',     slot: 'weapon', element: 'electronic', power: 35, price: nil, tier: 2,
      material_key: 'thunder_crystal', material_count: 5, required_equipment_key: 'thunder_sword' },
    # --- 武器 tier3(クラフト専用、フェーズ2の属性素材+tier2の武器が必要) ---
    { id: 16, key: 'fang_lance',        name: '魔獣喰らいの大槍',   slot: 'weapon', element: 'meat',       power: 50, price: nil, tier: 3,
      material_key: 'beast_fang',   material_count: 5, required_equipment_key: 'deep_spear' },
    { id: 17, key: 'thorn_greatsword',  name: '古代樹の大剣',       slot: 'weapon', element: 'plant',      power: 50, price: nil, tier: 3,
      material_key: 'ancient_seed', material_count: 5, required_equipment_key: 'scorching_blade' },
    { id: 18, key: 'core_axe',          name: '精密稼働の両手斧',   slot: 'weapon', element: 'electronic', power: 50, price: nil, tier: 3,
      material_key: 'precision_core', material_count: 5, required_equipment_key: 'thunder_axe' },

    # --- 防具 tier1(購入可能、無属性のベース装備) ---
    { id: 9,  key: 'cloth_robe',       name: '布の服',         slot: 'armor', element: 'none', power: 8,  price: 300, tier: 1 },
    { id: 10, key: 'leather_armor',    name: '革の鎧',         slot: 'armor', element: 'none', power: 15, price: 800, tier: 1 },
    { id: 11, key: 'iron_armor',       name: '鉄の鎧',         slot: 'armor', element: 'none', power: 22, price: 1800, tier: 1 },
    { id: 12, key: 'adventurer_cloak', name: '冒険者のマント', slot: 'armor', element: 'none', power: 12, price: 500, tier: 1 },
    # --- 防具 tier2(クラフト専用、属性素材+tier1の下位防具(鉄の鎧)が必要) ---
    { id: 13, key: 'scale_armor',    name: '牙飾りの鎧',   slot: 'armor', element: 'meat',       power: 32, price: nil, tier: 2,
      material_key: 'deep_scale',      material_count: 5, required_equipment_key: 'iron_armor' },
    { id: 14, key: 'volcanic_armor', name: '蔦纏いの鎧',   slot: 'armor', element: 'plant',      power: 32, price: nil, tier: 2,
      material_key: 'scorching_shard', material_count: 5, required_equipment_key: 'iron_armor' },
    { id: 15, key: 'thunder_mail',   name: '電子装甲の鎧', slot: 'armor', element: 'electronic', power: 32, price: nil, tier: 2,
      material_key: 'thunder_crystal', material_count: 5, required_equipment_key: 'iron_armor' },
    # --- 防具 tier3(クラフト専用、フェーズ2の属性素材+tier2の防具が必要) ---
    { id: 19, key: 'fang_plate',  name: '魔獣喰らいの鎧', slot: 'armor', element: 'meat',       power: 45, price: nil, tier: 3,
      material_key: 'beast_fang',   material_count: 5, required_equipment_key: 'scale_armor' },
    { id: 20, key: 'thorn_plate', name: '古代樹の鎧',     slot: 'armor', element: 'plant',      power: 45, price: nil, tier: 3,
      material_key: 'ancient_seed', material_count: 5, required_equipment_key: 'volcanic_armor' },
    { id: 21, key: 'core_plate',  name: '精密稼働の鎧',   slot: 'armor', element: 'electronic', power: 45, price: nil, tier: 3,
      material_key: 'precision_core', material_count: 5, required_equipment_key: 'thunder_mail' }
  ].freeze

  def self.find_by_key(key)
    find_by(key: key)
  end

  def purchasable?
    price.present?
  end

  def craftable?
    material_key.present?
  end

  def required_equipment
    EquipmentMaster.find_by_key(required_equipment_key)
  end

  # 購入・クラフトに必要な信用ポイント(credit_point)。強い装備ほど多く必要
  def credit_point_cost
    power * CREDIT_POINT_COST_MULTIPLIER
  end

  def element_label
    ELEMENTS.fetch(element, element)
  end

  def tier_label
    "ティア#{tier}"
  end
end
