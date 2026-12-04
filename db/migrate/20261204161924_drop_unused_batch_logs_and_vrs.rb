class DropUnusedBatchLogsAndVrs < ActiveRecord::Migration[7.2]
  def up
    drop_table :batch_logs
    drop_table :vrs
  end

  def down
    create_table :batch_logs do |t|
      t.date :target_date, null: false
      t.integer :hour, null: false
      t.integer :purchased_count, null: false, default: 0
      t.integer :total_amount, null: false, default: 0

      t.timestamps
    end
    add_index :batch_logs, [:target_date, :hour]

    create_table :vrs do |t|
      t.integer :user_id
      t.string :title

      t.timestamps precision: nil
    end
  end
end
