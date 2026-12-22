class AddPixelGridToEquipmentMasters < ActiveRecord::Migration[7.2]
  def change
    add_column :equipment_masters, :pixel_grid, :text, null: false, default: ''
    remove_column :equipment_masters, :shape, :string
  end
end
