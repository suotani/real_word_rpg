class CreateMaterialInventories < ActiveRecord::Migration[7.2]
  def change
    create_table :material_inventories do |t|
      t.references :user, null: false, foreign_key: true
      t.string :material_key, null: false
      t.integer :quantity, null: false, default: 0

      t.timestamps
    end

    add_index :material_inventories, [:user_id, :material_key], unique: true
  end
end
