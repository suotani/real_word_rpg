class AdventurersController < ApplicationController
  before_action :authenticate_user!

  def index
    @adventurers = current_user.adventurers
  end

  def new
    @adventurer = current_user.adventurers.new
  end

  def create
    @adventurer = current_user.adventurers.new(adventurer_params)
    if @adventurer.save
      redirect_to adventurer_path(@adventurer), notice: "#{@adventurer.name}を仲間にしました"
    else
      flash.now[:alert] = @adventurer.errors.full_messages.join('、')
      render :new
    end
  end

  def show
    @adventurer = current_user.adventurers.find(params[:id])
    @stages = StageMaster.all
    @recent_logs = @adventurer.adventure_logs.order(created_at: :desc).limit(10)
    @materials = current_user.material_inventories.where('quantity > 0')
  end

  private

  def adventurer_params
    params.require(:adventurer).permit(:name)
  end
end
