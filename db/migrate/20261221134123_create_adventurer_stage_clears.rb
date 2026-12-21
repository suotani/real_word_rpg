class CreateAdventurerStageClears < ActiveRecord::Migration[7.2]
  def change
    create_table :adventurer_stage_clears do |t|
      t.references :adventurer, null: false, foreign_key: true
      t.string :stage_key, null: false

      t.timestamps
    end

    # 同じステージの初回クリアを二重に記録しないようにDBレベルでも防ぐ
    add_index :adventurer_stage_clears, [:adventurer_id, :stage_key], unique: true
  end
end
