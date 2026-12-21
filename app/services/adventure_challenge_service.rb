# 冒険者をステージに挑戦させる。
# 成功率 = clamp(50% + (総戦闘力 - 難易度) × 5%, 5%, 95%)
# 総戦闘力は Adventurer#total_power（武器power×属性相性 + 防具power）。
# 成否・報酬は呼び出し時点(ディスパッチ時)で即座に確定・付与する(User.balance・MaterialInventoryは
# ここで増える)が、プレイヤーに結果を見せるのはEXPEDITION_DURATION(10分)後。それまでは
# Adventurer#expedition_pending?がtrueになり、次の挑戦はできない(「結果は出ているが、
# わかるのは10分後」という冒険者システムらしい間を作るための仕組み。成否自体を遅延させる
# わけではないので、再現性(乱数のタイミング)や経済的な整合性には影響しない)。
# 挑戦の詳細(成否・報酬額等)はAdventurerExpeditionに記録し、resolves_at経過後に画面へ表示する。
# どのステージに初めて成功したかはAdventurerStageClearにも記録し、フェーズ解禁の判定に使う。
class AdventureChallengeService
  Result = Struct.new(:stage, :success, :reward_money, :material_name, :material_count, keyword_init: true)

  SUCCESS_RATE_BASE = 0.5
  SUCCESS_RATE_PER_POWER_DIFF = 0.05
  MIN_SUCCESS_RATE = 0.05
  MAX_SUCCESS_RATE = 0.95
  EXPEDITION_DURATION = 10.minutes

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
    unless @adventurer.phase_unlocked?(@stage.phase)
      raise ArgumentError, "フェーズ#{@stage.phase}はまだ解禁されていません(前のフェーズのステージを全てクリアしてください)"
    end
    if @adventurer.expedition_pending?
      raise ArgumentError, '冒険者は探索中です。結果が分かるまで次の探索には出せません'
    end

    power = @adventurer.total_power(@stage)
    success = rand < success_rate(power)
    result = Result.new(stage: @stage, success:, reward_money: 0, material_name: nil, material_count: nil)

    ActiveRecord::Base.transaction do
      @adventurer.record_challenge!
      grant_reward!(result) if success
      dispatched_at = Time.current
      @adventurer.adventurer_expeditions.create!(
        stage_key: @stage.key,
        success: result.success,
        reward_money: result.reward_money,
        material_key: result.success ? @stage.material_key : nil,
        material_count: result.material_count,
        dispatched_at:,
        resolves_at: dispatched_at + EXPEDITION_DURATION
      )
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
    AdventurerStageClear.find_or_create_by!(adventurer: @adventurer, stage_key: @stage.key)

    result.reward_money = reward_money
    result.material_name = @stage.material_name
    result.material_count = material_count
  end
end
