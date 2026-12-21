class CreateEquipmentMasters < ActiveRecord::Migration[7.2]
  def change
    create_table :equipment_masters do |t|
      t.string  :key, null: false
      t.string  :name, null: false
      t.string  :slot, null: false
      t.string  :element, null: false, default: 'none'
      t.string  :shape, null: false
      t.integer :tier, null: false
      t.integer :power, null: false
      t.integer :price
      t.string  :material_key
      t.integer :material_count
      t.string  :required_equipment_key

      t.timestamps
    end

    add_index :equipment_masters, :key, unique: true
  end
end
