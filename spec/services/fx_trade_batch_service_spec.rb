require 'rails_helper'

# ブローカー側の状態がこのアプリの想定と矛盾した時、単に例外で終わらせず
# 「現状どうなっているか」(建玉の詳細・ローカル台帳との対応)を診断してnoteに残すことを確認する。
# open_position/close_positionはprivateだが、実資金を扱う重要なロジックのため直接テストする。
RSpec.describe FxTradeBatchService do
  subject(:service) { described_class.new }

  let(:setting) { FxBotSetting.create!(strategy: 'ny_rollover_dip', size: 1000, stop_loss_yen: 0.15) }

  describe '#open_position(private) で想定外の建玉が見つかった場合' do
    it '対応する決済漏れのentryが見つかれば、その詳細をメッセージに含めて例外を出す' do
      FxTradeLog.create!(trade_date: 3.days.ago.to_date, strategy: 'dip_bounce', event: 'entry',
                          side: 'BUY', size: 1000, price: 158.4)
      allow(GmoCoinApi).to receive(:get_position).and_return(['BUY', 1000, -120.5])

      expect do
        service.send(:open_position, FxStrategies::NyRolloverDip, setting, 158.0)
      end.to raise_error(RuntimeError) { |e|
        expect(e.message).to include('side=BUY')
        expect(e.message).to include('評価損益=-120.5円')
        expect(e.message).to include('dip_bounce')
        expect(e.message).to include('決済されずに残っている')
      }
    end

    it '対応するentryが見つからない場合はその旨のメッセージになる' do
      allow(GmoCoinApi).to receive(:get_position).and_return(['SELL', 1000, 50.0])

      expect do
        service.send(:open_position, FxStrategies::NyRolloverDip, setting, 158.0)
      end.to raise_error(RuntimeError, /対応するエントリー記録が見つかりません/)
    end

    it '例外発生時はclaim(entryのFxTradeLog行)を削除する(次回再試行できるようにするため)' do
      allow(GmoCoinApi).to receive(:get_position).and_return(['BUY', 1000, 0])

      expect do
        begin
          service.send(:open_position, FxStrategies::NyRolloverDip, setting, 158.0)
        rescue StandardError
          nil
        end
      end.not_to change(FxTradeLog, :count)
    end
  end

  describe '#close_position(private) でブローカーに建玉が見つからない場合' do
    it 'ローカル台帳のentry情報(戦略・価格・日時)を含むメッセージになる' do
      entry = FxTradeLog.create!(trade_date: Date.current, strategy: 'ny_rollover_dip', event: 'entry',
                                  side: 'SELL', size: 1000, price: 158.5)
      allow(GmoCoinApi).to receive(:get_position).and_return([nil, nil, nil])

      expect do
        service.send(:close_position, FxStrategies::NyRolloverDip, setting, 'time_exit', entry)
      end.to raise_error(RuntimeError) { |e|
        expect(e.message).to include('no open position at broker')
        expect(e.message).to include('ny_rollover_dip')
        expect(e.message).to include('price=158.5')
      }
    end
  end
end
