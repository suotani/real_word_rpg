class Admin::StockHoldingsController < Admin::ApplicationController
  def index
    @holdings = StockHolding.all
    @sell_thresholds = @holdings.index_with { |h| StockScreeningRun.latest_sell_threshold_price(h.code) }
  end

  def refresh_prices
    StockHolding.refresh_all_prices!
    redirect_to admin_stock_holdings_path, notice: '保有株の現在価格を更新しました'
  end

  def update
    holding = StockHolding.find(params[:id])
    if holding.update(bought_price: params[:stock_holding][:bought_price])
      redirect_to admin_stock_holdings_path, notice: "#{holding.name}の購入価格を更新しました"
    else
      redirect_to admin_stock_holdings_path, alert: holding.errors.full_messages.join('、')
    end
  end

  def destroy
    holding = StockHolding.find(params[:id])
    holding.destroy
    redirect_to admin_stock_holdings_path, notice: "#{holding.name}の保有登録を削除しました"
  end
end
