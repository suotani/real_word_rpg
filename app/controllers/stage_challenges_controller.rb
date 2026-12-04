class StageChallengesController < ApplicationController
  before_action :authenticate_user!

  def create
    adventurer = current_user.adventurers.find(params[:adventurer_id])
    log = AdventureChallengeService.challenge!(adventurer, params[:stage_key])
    stage = log.stage

    if log.success
      redirect_to adventurer_path(adventurer),
                  notice: "「#{stage.name}」に成功！ #{log.reward_money}円と#{stage.material_name}×#{log.material_count}を手に入れた"
    else
      redirect_to adventurer_path(adventurer), alert: "「#{stage.name}」に失敗した…"
    end
  rescue ArgumentError => e
    redirect_to adventurer_path(params[:adventurer_id]), alert: e.message
  end
end
