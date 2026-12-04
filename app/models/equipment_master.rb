# 冒険者の装備マスタ(ActiveHash、DBテーブルなし。Categoryと同じパターン)。
# slot: 'weapon'(武器、elementを持つ) / 'armor'(防具、elementなし)
# price: 購入可能な装備はここに価格(円、User.balanceで購入)。クラフト専用装備はnil
# material_key / material_count: クラフトに必要な素材(MaterialInventory)。購入専用装備はnil
class EquipmentMaster < ActiveHash::Base
  SLOTS = %w[weapon armor].freeze

  ELEMENTS = {
    'fire' => '火',
    'water' => '水',
    'thunder' => '雷',
    'ice' => '氷',
    'none' => '無'
  }.freeze

  self.data = [
    # --- 武器(購入可能、初期装備〜中堅) ---
    { id: 1, key: 'wooden_sword',    name: '木の剣',       slot: 'weapon', element: 'none',    power: 10, price: 300 },
    { id: 2, key: 'flame_sword',     name: '火炎の剣',     slot: 'weapon', element: 'fire',    power: 18, price: 1200 },
    { id: 3, key: 'aqua_sword',      name: '水流の剣',     slot: 'weapon', element: 'water',   power: 18, price: 1200 },
    { id: 4, key: 'thunder_sword',   name: '雷撃の剣',     slot: 'weapon', element: 'thunder', power: 18, price: 1200 },
    { id: 5, key: 'ice_sword',       name: '氷結の剣',     slot: 'weapon', element: 'ice',     power: 18, price: 1200 },
    # --- 武器(クラフト専用、特別な素材が必要) ---
    { id: 6, key: 'deep_spear',      name: '深海の大槍',   slot: 'weapon', element: 'water',   power: 35, price: nil,
      material_key: 'deep_scale',      material_count: 5 },
    { id: 7, key: 'scorching_blade', name: '灼熱の大剣',   slot: 'weapon', element: 'fire',    power: 35, price: nil,
      material_key: 'scorching_shard', material_count: 5 },
    { id: 8, key: 'thunder_axe',     name: '雷鳴の両手斧', slot: 'weapon', element: 'thunder', power: 35, price: nil,
      material_key: 'thunder_crystal', material_count: 5 },

    # --- 防具(購入可能) ---
    { id: 9,  key: 'cloth_robe',   name: '布の服',         slot: 'armor', element: nil, power: 8,  price: 300 },
    { id: 10, key: 'leather_armor', name: '革の鎧',        slot: 'armor', element: nil, power: 15, price: 800 },
    { id: 11, key: 'iron_armor',   name: '鉄の鎧',         slot: 'armor', element: nil, power: 22, price: 1800 },
    { id: 12, key: 'adventurer_cloak', name: '冒険者のマント', slot: 'armor', element: nil, power: 12, price: 500 },
    # --- 防具(クラフト専用) ---
    { id: 13, key: 'scale_armor',    name: '鱗の鎧',   slot: 'armor', element: nil, power: 32, price: nil,
      material_key: 'deep_scale',      material_count: 5 },
    { id: 14, key: 'volcanic_armor', name: '火山岩の鎧', slot: 'armor', element: nil, power: 32, price: nil,
      material_key: 'scorching_shard', material_count: 5 },
    { id: 15, key: 'thunder_mail',   name: '雷紋の鎧', slot: 'armor', element: nil, power: 32, price: nil,
      material_key: 'thunder_crystal', material_count: 5 }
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

  def element_label
    ELEMENTS.fetch(element, element)
  end
end
