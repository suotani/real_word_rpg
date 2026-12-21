class CreateAdventurerExpeditions < ActiveRecord::Migration[7.2]
  def change
    create_table :adventurer_expeditions do |t|
      t.references :adventurer, null: false, foreign_key: true
      t.string :stage_key, null: false
      t.boolean :success, null: false
      t.integer :reward_money, null: false, default: 0
      t.string :material_key
      t.integer :material_count
      t.datetime :dispatched_at, null: false
      t.datetime :resolves_at, null: false

      t.timestamps
    end
  end
end
