class Store::AdventurerEquipmentsController < Store::ApplicationController
  before_action :set_adventurer

  def index
    @equipment_masters = EquipmentMaster.all
    @owned_equipments = @adventurer.adventurer_equipments.order(:slot, :created_at)
    @material_quantities = current_user.material_inventories.pluck(:material_key, :quantity).to_h
  end

  def purchase
    AdventurerEquipment.purchase!(@adventurer, params[:equipment_key])
    redirect_to store_adventurer_adventurer_equipments_path(@adventurer), notice: '購入しました'
  rescue ArgumentError => e
    redirect_to store_adventurer_adventurer_equipments_path(@adventurer), alert: e.message
  end

  def craft
    AdventurerEquipment.craft!(@adventurer, params[:equipment_key])
    redirect_to store_adventurer_adventurer_equipments_path(@adventurer), notice: '作成しました'
  rescue ArgumentError => e
    redirect_to store_adventurer_adventurer_equipments_path(@adventurer), alert: e.message
  end

  def equip
    equipment = @adventurer.adventurer_equipments.find(params[:id])
    equipment.equip!
    redirect_to store_adventurer_adventurer_equipments_path(@adventurer), notice: "#{equipment.master.name}を装備しました"
  end

  private

  def set_adventurer
    @adventurer = current_user.adventurers.find(params[:adventurer_id])
  end
end
