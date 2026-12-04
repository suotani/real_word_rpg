class AddCreditSystemToUsers < ActiveRecord::Migration[7.2]
  def change
    add_column :users, :sales_balance,  :integer, null: false, default: 0
    add_column :users, :credit_point,   :integer, null: false, default: 0
    add_column :users, :max_loan_bonus, :integer, null: false, default: 0
  end
end
