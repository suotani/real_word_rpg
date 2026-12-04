require 'rails_helper'

RSpec.describe StockHolding do
  describe '.register!' do
    it '新規コードなら新しいレコードを作成する' do
      expect do
        described_class.register!(code: '6526', name: 'ソシオネクスト', price: 2000.0)
      end.to change(described_class, :count).by(1)

      holding = described_class.find_by(code: '6526')
      expect(holding.name).to eq('ソシオネクスト')
      expect(holding.bought_price).to eq(2000.0)
    end

    it '既存コードなら価格・日時を更新する(新規作成しない)' do
      described_class.register!(code: '6526', name: 'ソシオネクスト', price: 2000.0)

      expect do
        described_class.register!(code: '6526', name: 'ソシオネクスト', price: 2200.0)
      end.not_to change(described_class, :count)

      expect(described_class.find_by(code: '6526').bought_price).to eq(2200.0)
    end
  end

  describe '#price_change_pct' do
    it '購入価格からの変動率を計算する' do
      holding = described_class.new(bought_price: 2000.0)
      expect(holding.price_change_pct(2200.0)).to eq(10.0)
    end

    it '現在価格が無い場合はnilを返す' do
      holding = described_class.new(bought_price: 2000.0)
      expect(holding.price_change_pct(nil)).to be_nil
    end

    it '引数省略時はlatest_priceを使う' do
      holding = described_class.new(bought_price: 2000.0, latest_price: 1800.0)
      expect(holding.price_change_pct).to eq(-10.0)
    end
  end

  describe '.refresh_all_prices!' do
    it '全銘柄のlatest_price/price_checked_atを保存する' do
      holding1 = described_class.register!(code: '6526', name: 'ソシオネクスト', price: 2000.0)
      holding2 = described_class.register!(code: '2413', name: 'M3', price: 3000.0)
      allow(YahooFinanceClient).to receive(:latest_close).with('6526').and_return(2100.0)
      allow(YahooFinanceClient).to receive(:latest_close).with('2413').and_return(3200.0)

      described_class.refresh_all_prices!

      expect(holding1.reload.latest_price).to eq(2100.0)
      expect(holding2.reload.latest_price).to eq(3200.0)
      expect(holding1.price_checked_at).to be_present
    end

    it '取得失敗した銘柄は更新しない(既存値を保持)' do
      holding = described_class.register!(code: '6526', name: 'ソシオネクスト', price: 2000.0)
      holding.update!(latest_price: 1900.0, price_checked_at: 1.day.ago)
      allow(YahooFinanceClient).to receive(:latest_close).with('6526').and_return(nil)

      described_class.refresh_all_prices!

      expect(holding.reload.latest_price).to eq(1900.0)
    end
  end
end
