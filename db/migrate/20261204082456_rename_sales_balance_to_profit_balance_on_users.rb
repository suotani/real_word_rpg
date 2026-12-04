class RenameSalesBalanceToProfitBalanceOnUsers < ActiveRecord::Migration[7.2]
  def change
    rename_column :users, :sales_balance, :profit_balance
  end
end
