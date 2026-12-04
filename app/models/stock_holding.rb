# 「購入登録」した銘柄を、スクリーニング結果(StockScreeningRun)とは独立にコード単位で保持する。
#
# 各Runのprice/sell_threshold_priceはその回の分析時点のスナップショットなので、同じ銘柄が
# 別のRunにも出現すると、Run間で基準価格がずれる(実際に買った時点の価格とは無関係に、
# そのRunの分析時点の価格になってしまう)。実際に買った価格・日時はどのRunを見ていても
# 一貫して分かるように、Runとは別にこのテーブルで保持する。
class StockHolding < ApplicationRecord
  validates :code, presence: true, uniqueness: true
  validates :bought_price, presence: true, numericality: { greater_than: 0 }
  validates :bought_at, presence: true

  default_scope { order(bought_at: :desc) }

  def self.register!(code:, name:, price:)
    holding = find_or_initialize_by(code: code)
    holding.update!(name: name, bought_price: price, bought_at: Time.current)
    holding
  end

  def price_change_pct(current_price = latest_price)
    return nil unless current_price

    ((current_price.to_f - bought_price.to_f) / bought_price.to_f * 100).round(2)
  end

  # 全保有銘柄の現在価格をYahoo Financeから取得し、latest_price/price_checked_atに保存する。
  # StockScreeningRun#refresh_prices!と同じく、取得できなかった銘柄はスキップして
  # 既存の値をそのまま残す(一時的なAPI失敗で表示が消えないようにするため)。
  def self.refresh_all_prices!
    checked_at = Time.current
    all.find_each do |holding|
      price = YahooFinanceClient.latest_close(holding.code)
      next unless price

      holding.update!(latest_price: price.round(2), price_checked_at: checked_at)
    end
  end
end
