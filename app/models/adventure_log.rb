# ステージ挑戦の結果記録。
class AdventureLog < ApplicationRecord
  belongs_to :adventurer

  def stage
    StageMaster.find_by_key(stage_key)
  end
end
