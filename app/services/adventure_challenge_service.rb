# 冒険者をステージに挑戦させる(即時判定)。
# 成功率 = clamp(50% + (総戦闘力 - 難易度) × 5%, 5%, 95%)
# 総戦闘力は Adventurer#total_power（武器power×属性相性 + 防具power）。
# 成功時のみ報奨金(User.balance)と特別な素材(MaterialInventory)を獲得する。
# 挑戦の記録はログとして永続化せず、Adventurer#challenges_today/#last_challenge_dateの
# カウンタのみで1日の上限を管理する(呼び出し結果はResultとして返すのみ)。
class AdventureChallengeService
  Result = Struct.new(:stage, :success, :reward_money, :material_name, :material_count, keyword_init: true)

  SUCCESS_RATE_BASE = 0.5
  SUCCESS_RATE_PER_POWER_DIFF = 0.05
  MIN_SUCCESS_RATE = 0.05
  MAX_SUCCESS_RATE = 0.95

  def self.challenge!(adventurer, stage_key)
    new(adventurer, stage_key).challenge!
  end

  def initialize(adventurer, stage_key)
    @adventurer = adventurer
    @stage = StageMaster.find_by_key(stage_key)
    raise ArgumentError, 'ステージが見つかりません' unless @stage
  end

  def challenge!
    if @adventurer.challenges_remaining_today <= 0
      raise ArgumentError, "本日の挑戦回数(#{Adventurer::MAX_CHALLENGES_PER_DAY}回)を使い切っています"
    end

    power = @adventurer.total_power(@stage)
    success = rand < success_rate(power)
    result = Result.new(stage: @stage, success:, reward_money: 0, material_name: nil, material_count: nil)

    ActiveRecord::Base.transaction do
      @adventurer.record_challenge!
      grant_reward!(result) if success
    end

    result
  end

  private

  def success_rate(power)
    rate = SUCCESS_RATE_BASE + (power - @stage.difficulty) * SUCCESS_RATE_PER_POWER_DIFF
    rate.clamp(MIN_SUCCESS_RATE, MAX_SUCCESS_RATE)
  end

  def grant_reward!(result)
    reward_money = rand(@stage.reward_money_min..@stage.reward_money_max)
    material_count = rand(@stage.material_count_min..@stage.material_count_max)

    @adventurer.user.increment!(:balance, reward_money)
    MaterialInventory.add!(@adventurer.user, @stage.material_key, material_count)

    result.reward_money = reward_money
    result.material_name = @stage.material_name
    result.material_count = material_count
  end
end
