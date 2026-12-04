# 冒険ステージのマスタ(ActiveHash、DBテーブルなし。EquipmentMasterと同じパターン)。
# weak_element: このステージに弱点属性(武器のelementが一致すると1.5倍)
# resist_element: このステージの耐性属性(武器のelementが一致すると0.5倍)
# 成功時、reward_money_min〜maxのランダム額と、material_keyの素材をmaterial_count_min〜max個入手する
class StageMaster < ActiveHash::Base
  self.data = [
    {
      id: 1, key: 'shallow_cave', name: '浅瀬の洞窟', difficulty: 20,
      weak_element: 'fire', resist_element: 'water',
      reward_money_min: 100, reward_money_max: 300,
      material_key: 'deep_scale', material_name: '深海の鱗',
      material_count_min: 1, material_count_max: 2
    },
    {
      id: 2, key: 'dry_wasteland', name: '乾いた荒野', difficulty: 35,
      weak_element: 'water', resist_element: 'fire',
      reward_money_min: 300, reward_money_max: 600,
      material_key: 'scorching_shard', material_name: '灼熱の欠片',
      material_count_min: 1, material_count_max: 2
    },
    {
      id: 3, key: 'thunder_mountain', name: '雷鳴の山', difficulty: 55,
      weak_element: 'ice', resist_element: 'thunder',
      reward_money_min: 600, reward_money_max: 1200,
      material_key: 'thunder_crystal', material_name: '雷光の結晶',
      material_count_min: 1, material_count_max: 2
    }
  ].freeze

  def self.find_by_key(key)
    find_by(key: key)
  end

  # 武器の属性(element)に応じたダメージ倍率。弱点1.5倍・耐性0.5倍・それ以外(無属性含む)は1.0倍
  def element_multiplier(weapon_element)
    return 1.5 if weapon_element == weak_element
    return 0.5 if weapon_element == resist_element

    1.0
  end
end
