class AddLatestPriceToStockHoldings < ActiveRecord::Migration[7.2]
  def change
    add_column :stock_holdings, :latest_price, :decimal, precision: 12, scale: 2
    add_column :stock_holdings, :price_checked_at, :datetime
  end
end
