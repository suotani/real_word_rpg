class CreateCreditBenefitRedemptions < ActiveRecord::Migration[7.2]
  def change
    create_table :credit_benefit_redemptions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :benefit_key, null: false
      t.integer :points_spent, null: false

      t.timestamps
    end

    # 同じ特典を同じユーザーが二重に交換できないようにDBレベルでも防ぐ
    add_index :credit_benefit_redemptions, [:user_id, :benefit_key], unique: true
  end
end
