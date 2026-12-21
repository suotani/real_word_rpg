class Store::StageChallengesController < Store::ApplicationController
  def create
    adventurer = current_user.adventurers.find(params[:adventurer_id])
    result = AdventureChallengeService.challenge!(adventurer, params[:stage_key])

    redirect_to store_adventurer_path(adventurer),
                notice: "「#{result.stage.name}」に向かわせました。10分後に結果が分かります"
  rescue ArgumentError => e
    redirect_to store_adventurer_path(params[:adventurer_id]), alert: e.message
  end
end
