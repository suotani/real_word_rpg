# 冒険者がステージに初めて成功した記録。フェーズ解禁(Adventurer#phase_unlocked?)の判定に使う。
# (adventurer_id, stage_key)の一意制約があるため、2回目以降の成功ではレコードは増えない。
class AdventurerStageClear < ApplicationRecord
  belongs_to :adventurer

  validates :stage_key, presence: true, uniqueness: { scope: :adventurer_id }
end
