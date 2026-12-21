# 冒険ステージのマスタ(ActiveHash、DBテーブルなし。EquipmentMasterと同じパターン)。
# phase: ステージの階層。フェーズ1は植物/肉/電子部品の3属性すべてを含み、フェーズ2は同じ3属性の
#   強化版(高難易度・高報酬・上位の属性素材)。フェーズN(N>=2)はフェーズN-1の全ステージを
#   クリア済み(Adventurer#phase_unlocked?)でないと挑戦できない(AdventureChallengeServiceで判定)。
# weak_element: このステージに弱点属性(武器のelementが一致すると1.5倍)
# resist_element: このステージの耐性属性(武器のelementが一致すると0.5倍)
# 成功時、reward_money_min〜maxのランダム額と、material_keyの素材をmaterial_count_min〜max個入手する
class StageMaster < ActiveHash::Base
  self.data = [
    # --- フェーズ1 ---
    {
      id: 1, key: 'shallow_cave', name: '浅瀬の洞窟', phase: 1, difficulty: 20,
      weak_element: 'meat', resist_element: 'plant',
      reward_money_min: 100, reward_money_max: 300,
      material_key: 'deep_scale', material_name: '鋭い牙',
      material_count_min: 1, material_count_max: 2
    },
    {
      id: 2, key: 'dry_wasteland', name: '乾いた荒野', phase: 1, difficulty: 35,
      weak_element: 'plant', resist_element: 'electronic',
      reward_money_min: 300, reward_money_max: 600,
      material_key: 'scorching_shard', material_name: '巨大な種',
      material_count_min: 1, material_count_max: 2
    },
    {
      id: 3, key: 'thunder_mountain', name: '雷鳴の山', phase: 1, difficulty: 55,
      weak_element: 'electronic', resist_element: 'meat',
      reward_money_min: 600, reward_money_max: 1200,
      material_key: 'thunder_crystal', material_name: '精密部品',
      material_count_min: 1, material_count_max: 2
    },

    # --- フェーズ2(フェーズ1を全クリアすると解禁) ---
    {
      id: 4, key: 'deep_jungle', name: '深緑の密林', phase: 2, difficulty: 70,
      weak_element: 'meat', resist_element: 'plant',
      reward_money_min: 1500, reward_money_max: 2500,
      material_key: 'beast_fang', material_name: '魔獣の牙',
      material_count_min: 1, material_count_max: 2
    },
    {
      id: 5, key: 'thorn_ruins', name: '棘の遺跡', phase: 2, difficulty: 85,
      weak_element: 'plant', resist_element: 'electronic',
      reward_money_min: 2000, reward_money_max: 3200,
      material_key: 'ancient_seed', material_name: '古代の種',
      material_count_min: 1, material_count_max: 2
    },
    {
      id: 6, key: 'abandoned_factory', name: '廃棄工場跡', phase: 2, difficulty: 100,
      weak_element: 'electronic', resist_element: 'meat',
      reward_money_min: 2500, reward_money_max: 4000,
      material_key: 'precision_core', material_name: '精密コア',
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
