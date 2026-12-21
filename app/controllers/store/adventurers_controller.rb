class Store::AdventurersController < Store::ApplicationController
  before_action :redirect_if_adventurer_exists, only: [:new, :create]

  # 1ユーザー1冒険者までなので、既にいればその冒険者へ、いなければ作成画面へ振り分ける
  def index
    adventurer = current_user.adventurers.first
    if adventurer
      redirect_to store_adventurer_path(adventurer)
    else
      redirect_to new_store_adventurer_path
    end
  end

  def new
    @adventurer = current_user.adventurers.new
  end

  def create
    @adventurer = current_user.adventurers.new(adventurer_params)
    if @adventurer.save
      redirect_to store_adventurer_path(@adventurer), notice: "#{@adventurer.name}を仲間にしました"
    else
      flash.now[:alert] = @adventurer.errors.full_messages.join('、')
      render :new
    end
  end

  def show
    @adventurer = current_user.adventurers.find(params[:id])
    @stages_by_phase = StageMaster.all.group_by(&:phase).sort.to_h
    @materials = current_user.material_inventories.where('quantity > 0')
    @current_expedition = @adventurer.current_expedition
  end

  private

  def redirect_if_adventurer_exists
    adventurer = current_user.adventurers.first
    redirect_to store_adventurer_path(adventurer), notice: 'すでに冒険者がいます' if adventurer
  end

  def adventurer_params
    params.require(:adventurer).permit(:name)
  end
end
