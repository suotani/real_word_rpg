class Store::StageChallengesController < Store::ApplicationController
  def create
    adventurer = current_user.adventurers.find(params[:adventurer_id])
    result = AdventureChallengeService.challenge!(adventurer, params[:stage_key])

    if result.success
      redirect_to store_adventurer_path(adventurer),
                  notice: "「#{result.stage.name}」に成功！ #{result.reward_money}円と#{result.material_name}×#{result.material_count}を手に入れた"
    else
      redirect_to store_adventurer_path(adventurer), alert: "「#{result.stage.name}」に失敗した…"
    end
  rescue ArgumentError => e
    redirect_to store_adventurer_path(params[:adventurer_id]), alert: e.message
  end
end
