# 冒険者の探索結果(AdventurerExpedition)を一覧で確認する画面。
# ダッシュボード(store/adventurers#show)の「探索中/前回の探索結果」カードは直近1件だけだが、
# こちらは過去の全件を新しい順に表示する(resolves_atを過ぎるまでは中身を明かさない)。
class Store::AdventurerExpeditionsController < Store::ApplicationController
  def index
    @adventurer = current_user.adventurers.find(params[:adventurer_id])
    @expeditions = @adventurer.adventurer_expeditions.order(dispatched_at: :desc)
  end
end
