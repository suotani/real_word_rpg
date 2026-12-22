class AddCustomPaletteToEquipmentMasters < ActiveRecord::Migration[7.2]
  def change
    add_column :equipment_masters, :custom_palette, :json, null: false, default: {}
  end
end
