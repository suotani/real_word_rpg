# 冒険者システムの主役。CharactorとUser.balanceを共有する以外は無関係(別システム)。
# 1ユーザーにつき1人まで(user_idに一意制約あり)。
class Adventurer < ApplicationRecord
  belongs_to :user
  has_many :adventurer_equipments, dependent: :destroy
  has_many :adventurer_stage_clears, dependent: :destroy
  has_many :adventurer_expeditions, dependent: :destroy

  validates :name, presence: true
  validates :user_id, uniqueness: true

  MAX_CHALLENGES_PER_DAY = 3

  def equipped(slot)
    adventurer_equipments.find_by(slot: slot, equipped: true)
  end

  # 本日(どのステージでも合計)挑戦した回数。日付が変わっていれば0(リセット済み扱い)
  def challenges_today_count
    return 0 unless last_challenge_date == Date.current

    challenges_today
  end

  def challenges_remaining_today
    [MAX_CHALLENGES_PER_DAY - challenges_today_count, 0].max
  end

  # 挑戦1回分を記録する(日付が変わっていればカウンタを1にリセットしてから記録)
  def record_challenge!
    if last_challenge_date == Date.current
      increment!(:challenges_today)
    else
      update!(last_challenge_date: Date.current, challenges_today: 1)
    end
  end

  # フェーズ1は常に解禁。フェーズN(N>=2)は、フェーズN-1の全ステージをクリア済みの場合のみ解禁
  def phase_unlocked?(phase)
    return true if phase <= 1

    required_stage_keys = StageMaster.where(phase: phase - 1).map(&:key)
    return true if required_stage_keys.empty?

    cleared_stage_keys = adventurer_stage_clears.where(stage_key: required_stage_keys).pluck(:stage_key)
    (required_stage_keys - cleared_stage_keys).empty?
  end

  # 直近の探索(AdventurerExpedition)。結果がまだ明らかになっていない(pending?)間は
  # 新たな探索に出せない(#expedition_pending?)
  def current_expedition
    adventurer_expeditions.order(dispatched_at: :desc).first
  end

  def expedition_pending?
    current_expedition&.pending? || false
  end

  # 装備中の武器・防具のpowerを、武器はステージの属性相性(弱点1.5倍/耐性0.5倍)を掛けた上で合計する
  def total_power(stage)
    weapon = equipped('weapon')
    armor = equipped('armor')

    weapon_power = weapon ? weapon.master.power * stage.element_multiplier(weapon.master.element) : 0
    armor_power = armor ? armor.master.power : 0

    weapon_power + armor_power
  end
end
