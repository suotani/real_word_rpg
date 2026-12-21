# 冒険者の探索(ステージ挑戦)1回分の記録。
# 成否・報酬は AdventureChallengeService がディスパッチ時点(dispatched_at)で即座に確定・
# 付与済みだが、プレイヤーに結果を見せるのは resolves_at(dispatched_at + 10分)を過ぎてから。
# resolves_atを過ぎるまでは Adventurer#expedition_pending? が true になり、次の探索には出せない。
class AdventurerExpedition < ApplicationRecord
  belongs_to :adventurer

  validates :stage_key, presence: true

  def pending?
    resolves_at > Time.current
  end

  def stage
    StageMaster.find_by_key(stage_key)
  end

  def material_name
    return nil unless material_key

    StageMaster.find_by(material_key:)&.material_name
  end

  def remaining_seconds
    [(resolves_at - Time.current).to_i, 0].max
  end
end
