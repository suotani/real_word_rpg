require 'rails_helper'

RSpec.describe FxTradeLog do
  describe '.find_orphaned_entry' do
    it 'side・sizeが一致し、closeが記録されていない直近のentryを返す' do
      FxTradeLog.create!(trade_date: 3.days.ago.to_date, strategy: 'dip_bounce', event: 'entry',
                          side: 'BUY', size: 1000, price: 158.4)

      orphan = FxTradeLog.find_orphaned_entry(side: 'BUY', size: 1000)

      expect(orphan.strategy).to eq('dip_bounce')
      expect(orphan.price.to_f).to eq(158.4)
    end

    it 'closeが記録されている(決済済み)entryは対象にしない' do
      trade_date = 3.days.ago.to_date
      FxTradeLog.create!(trade_date:, strategy: 'dip_bounce', event: 'entry', side: 'BUY', size: 1000, price: 158.4)
      FxTradeLog.create!(trade_date:, strategy: 'dip_bounce', event: 'close', reason: 'time_exit')

      expect(FxTradeLog.find_orphaned_entry(side: 'BUY', size: 1000)).to be_nil
    end

    it 'side・sizeが一致しないentryは対象にしない' do
      FxTradeLog.create!(trade_date: 3.days.ago.to_date, strategy: 'dip_bounce', event: 'entry',
                          side: 'SELL', size: 1000, price: 158.4)

      expect(FxTradeLog.find_orphaned_entry(side: 'BUY', size: 1000)).to be_nil
    end

    it '複数の決済漏れがある場合は最も新しいtrade_dateのものを返す' do
      FxTradeLog.create!(trade_date: 10.days.ago.to_date, strategy: 'ny_rollover_dip', event: 'entry',
                          side: 'BUY', size: 1000, price: 150.0)
      FxTradeLog.create!(trade_date: 3.days.ago.to_date, strategy: 'dip_bounce', event: 'entry',
                          side: 'BUY', size: 1000, price: 158.4)

      orphan = FxTradeLog.find_orphaned_entry(side: 'BUY', size: 1000)

      expect(orphan.strategy).to eq('dip_bounce')
    end

    it 'exclude_idで指定したレコード自身は対象にしない' \
       '(呼び出し元が二重発注防止の予約行を先に作っている場合、その行自体を誤検出しないようにするため)' do
      own_claim = FxTradeLog.create!(trade_date: Date.current, strategy: 'ny_rollover_dip', event: 'entry',
                                      side: 'SELL', size: 1000, price: 158.5)

      expect(FxTradeLog.find_orphaned_entry(side: 'SELL', size: 1000, exclude_id: own_claim.id)).to be_nil
    end
  end
end
