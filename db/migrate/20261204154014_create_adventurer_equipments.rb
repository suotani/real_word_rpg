class CreateAdventurerEquipments < ActiveRecord::Migration[7.2]
  def change
    create_table :adventurer_equipments do |t|
      t.references :adventurer, null: false, foreign_key: true
      t.string :equipment_key, null: false
      t.string :slot, null: false
      t.boolean :equipped, null: false, default: false

      t.timestamps
    end

    # 同じスロットで複数equipped: trueを許さない(アプリ側のequip!でも保証するが、保険としてDB制約も入れる)
    add_index :adventurer_equipments, [:adventurer_id, :slot],
              unique: true,
              where: "equipped = true",
              name: 'idx_adventurer_equipments_one_equipped_per_slot'
  end
end
