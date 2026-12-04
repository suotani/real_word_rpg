require 'rails_helper'

RSpec.describe User, '銀行機能' do
  subject(:user) { create(:user, balance: 0) }

  describe '#borrow!' do
    context '残枠の範囲内で借入する場合' do
      it '残高と loan_amount が増加する' do
        user.borrow!(100_000)
        expect(user.balance).to eq(100_000)
        expect(user.loan_amount).to eq(100_000)
      end

      it '複数回借入できる' do
        user.borrow!(100_000)
        user.borrow!(150_000)
        expect(user.loan_amount).to eq(250_000)
        expect(user.balance).to eq(250_000)
      end

      it '残枠ちょうどまで借入できる' do
        user.borrow!(User::MAX_LOAN)
        expect(user.loan_amount).to eq(User::MAX_LOAN)
      end
    end

    context '上限を超える場合' do
      it '上限額（300,000円）を超えるとエラー' do
        expect { user.borrow!(User::MAX_LOAN + 1) }.to raise_error(ArgumentError, /借入可能残枠を超えています/)
      end

      it '累計が上限を超えるとエラー' do
        user.borrow!(200_000)
        expect { user.borrow!(150_000) }.to raise_error(ArgumentError, /借入可能残枠を超えています/)
      end

      it 'エラー時に残高・loan_amount は変わらない' do
        expect { user.borrow!(User::MAX_LOAN + 1) }.to raise_error(ArgumentError)
        expect(user.reload.balance).to eq(0)
        expect(user.reload.loan_amount).to eq(0)
      end
    end

    context '0円以下を指定した場合' do
      it 'エラーになる' do
        expect { user.borrow!(0) }.to raise_error(ArgumentError, /1円以上/)
      end
    end
  end

  describe '#repay!' do
    before do
      user.borrow!(100_000)
      user.update!(profit_balance: 100_000)
    end

    context '残高・借入残高の範囲内で返済する場合' do
      it '残高と loan_amount が減少する' do
        user.repay!(30_000)
        expect(user.balance).to eq(70_000)
        expect(user.loan_amount).to eq(70_000)
      end

      it '全額返済できる' do
        user.repay!(100_000)
        expect(user.balance).to eq(0)
        expect(user.loan_amount).to eq(0)
        expect(user.in_debt?).to be false
      end

      it '一部返済後に再び借入できる' do
        user.repay!(50_000)
        user.borrow!(50_000)
        expect(user.loan_amount).to eq(100_000)
        expect(user.remaining_loan_capacity).to eq(200_000)
      end
    end

    context '借入残高を超える金額を返済しようとした場合' do
      it 'エラーになる' do
        expect { user.repay!(100_001) }.to raise_error(ArgumentError, /借入残高を超えています/)
      end

      it 'エラー時に残高・loan_amount は変わらない' do
        expect { user.repay!(100_001) }.to raise_error(ArgumentError)
        expect(user.reload.balance).to eq(100_000)
        expect(user.reload.loan_amount).to eq(100_000)
      end
    end

    context '所持金が不足している場合' do
      before { user.deduct!(user.balance) }  # 残高を0にする

      it 'エラーになる' do
        expect { user.repay!(1) }.to raise_error(ArgumentError, /残高が不足しています/)
      end
    end

    context '0円以下を指定した場合' do
      it 'エラーになる' do
        expect { user.repay!(0) }.to raise_error(ArgumentError, /1円以上/)
      end
    end

    context '利益が不足している場合' do
      before { user.update!(profit_balance: 10_000) }

      it 'エラーになる' do
        expect { user.repay!(30_000) }.to raise_error(ArgumentError, /利益が不足しています/)
      end

      it 'エラー時に残高・loan_amount・profit_balance は変わらない' do
        expect { user.repay!(30_000) }.to raise_error(ArgumentError)
        expect(user.reload.balance).to eq(100_000)
        expect(user.reload.loan_amount).to eq(100_000)
        expect(user.reload.profit_balance).to eq(10_000)
      end
    end

    it '返済額と同額の信用ポイントが付与される' do
      expect { user.repay!(30_000) }.to change(user, :credit_point).by(30_000)
    end

    it '返済すると profit_balance が返済額だけ減る' do
      user.repay!(30_000)
      expect(user.profit_balance).to eq(70_000)
    end
  end

  describe '#redeem_credit_benefit!' do
    before { user.update!(credit_point: 1_000) }

    it 'ポイントを消費して max_loan_bonus が増え、借入上限が上がる' do
      user.redeem_credit_benefit!('max_loan_up')
      expect(user.credit_point).to eq(0)
      expect(user.max_loan_bonus).to eq(50_000)
      expect(user.effective_max_loan).to eq(User::MAX_LOAN + 50_000)
    end

    it '同じ特典は2回交換できない' do
      user.redeem_credit_benefit!('max_loan_up')
      user.update!(credit_point: 1_000)
      expect { user.redeem_credit_benefit!('max_loan_up') }.to raise_error(ArgumentError, /既に交換済み/)
    end

    it 'ポイントが不足しているとエラーになる' do
      user.update!(credit_point: 999)
      expect { user.redeem_credit_benefit!('max_loan_up') }.to raise_error(ArgumentError, /信用ポイントが不足しています/)
    end

    it '存在しない特典キーを指定するとエラーになる' do
      expect { user.redeem_credit_benefit!('unknown') }.to raise_error(ArgumentError, /特典が見つかりません/)
    end
  end

  describe '#remaining_loan_capacity' do
    it '初期値は MAX_LOAN' do
      expect(user.remaining_loan_capacity).to eq(User::MAX_LOAN)
    end

    it '借入額分だけ減る' do
      user.borrow!(80_000)
      expect(user.remaining_loan_capacity).to eq(User::MAX_LOAN - 80_000)
    end

    it '返済すると残枠が回復する' do
      user.borrow!(80_000)
      user.update!(profit_balance: 30_000)
      user.repay!(30_000)
      expect(user.remaining_loan_capacity).to eq(User::MAX_LOAN - 50_000)
    end
  end
end
