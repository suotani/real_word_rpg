require 'rails_helper'

RSpec.describe 'Admin::StockHoldings', type: :request do
  describe 'GET /admin/stock_holdings' do
    let(:admin) { create(:user, admin: true) }
    let!(:holding) { StockHolding.register!(code: '6526', name: 'ソシオネクスト', price: 2000.0) }

    context '管理者としてログイン中' do
      before { sign_in admin }

      it '現在価格を未確認の場合は「未確認」と表示する(外部APIを呼ばない)' do
        expect(YahooFinanceClient).not_to receive(:latest_close)

        get admin_stock_holdings_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('ソシオネクスト')
        expect(response.body).to include('未確認')
      end

      it '確認済みの現在価格・変動率を表示する' do
        holding.update!(latest_price: 2200.0, price_checked_at: Time.current)

        get admin_stock_holdings_path

        expect(response.body).to include('+10.0%')
      end

      it '最新Runのsell_threshold_priceを超えていれば赤背景・「売り時」を表示する' do
        StockScreeningRun.create!(
          generated_at: Time.current,
          result_data: { 'candidates' => [{ 'code' => '6526', 'sell_threshold_price' => 2100.0 }] }
        )
        holding.update!(latest_price: 2200.0, price_checked_at: Time.current)

        get admin_stock_holdings_path

        expect(response.body).to include('売り時')
        expect(response.body).to include('table-danger')
      end
    end

    context '非管理者ユーザーの場合' do
      before { sign_in create(:user, admin: false) }

      it 'root_pathにリダイレクトする' do
        get admin_stock_holdings_path
        expect(response).to redirect_to(root_path)
      end
    end

    context '未ログインの場合' do
      it 'ログイン画面にリダイレクトする' do
        get admin_stock_holdings_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe 'PATCH /admin/stock_holdings/:id' do
    let(:admin) { create(:user, admin: true) }
    let!(:holding) { StockHolding.register!(code: '6526', name: 'ソシオネクスト', price: 2000.0) }

    before { sign_in admin }

    it '購入価格を更新する' do
      patch admin_stock_holding_path(holding), params: { stock_holding: { bought_price: 1800.0 } }

      expect(holding.reload.bought_price).to eq(1800.0)
      expect(response).to redirect_to(admin_stock_holdings_path)
    end

    it '不正な値(0以下)の場合は更新せずエラーを表示する' do
      patch admin_stock_holding_path(holding), params: { stock_holding: { bought_price: 0 } }

      expect(holding.reload.bought_price).to eq(2000.0)
      expect(flash[:alert]).to be_present
    end
  end

  describe 'POST /admin/stock_holdings/refresh_prices' do
    let(:admin) { create(:user, admin: true) }
    let!(:holding) { StockHolding.register!(code: '6526', name: 'ソシオネクスト', price: 2000.0) }

    before { sign_in admin }

    it '全保有銘柄の現在価格・確認時刻を保存する' do
      allow(YahooFinanceClient).to receive(:latest_close).with('6526').and_return(2200.0)

      post refresh_prices_admin_stock_holdings_path

      holding.reload
      expect(holding.latest_price).to eq(2200.0)
      expect(holding.price_checked_at).to be_present
      expect(response).to redirect_to(admin_stock_holdings_path)
    end

    it '取得失敗した銘柄は既存の値を保持する' do
      holding.update!(latest_price: 1900.0, price_checked_at: 1.day.ago)
      allow(YahooFinanceClient).to receive(:latest_close).with('6526').and_return(nil)

      post refresh_prices_admin_stock_holdings_path

      expect(holding.reload.latest_price).to eq(1900.0)
    end
  end

  describe 'DELETE /admin/stock_holdings/:id' do
    let(:admin) { create(:user, admin: true) }
    let!(:holding) { StockHolding.register!(code: '6526', name: 'ソシオネクスト', price: 2000.0) }

    before { sign_in admin }

    it '保有登録を削除する' do
      expect do
        delete admin_stock_holding_path(holding)
      end.to change(StockHolding, :count).by(-1)

      expect(response).to redirect_to(admin_stock_holdings_path)
    end
  end
end
