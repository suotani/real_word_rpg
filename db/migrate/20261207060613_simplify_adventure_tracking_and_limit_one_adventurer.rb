class SimplifyAdventureTrackingAndLimitOneAdventurer < ActiveRecord::Migration[7.2]
  def up
    drop_table :adventure_logs

    add_column :adventurers, :last_challenge_date, :date
    add_column :adventurers, :challenges_today, :integer, null: false, default: 0

    # references生成時の非ユニークindexをユニークに差し替える(1ユーザー1冒険者まで)
    remove_index :adventurers, :user_id
    add_index :adventurers, :user_id, unique: true
  end

  def down
    remove_index :adventurers, :user_id
    add_index :adventurers, :user_id

    remove_column :adventurers, :challenges_today
    remove_column :adventurers, :last_challenge_date

    create_table :adventure_logs do |t|
      t.references :adventurer, null: false, foreign_key: true
      t.string :stage_key, null: false
      t.boolean :success, null: false
      t.integer :reward_money, null: false, default: 0
      t.string :material_key
      t.integer :material_count

      t.timestamps
    end
  end
end
