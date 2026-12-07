require 'rails_helper'

RSpec.describe AdventureChallengeService do
  let(:user) { create(:user, balance: 0) }
  let(:adventurer) { create(:adventurer, user:) }

  describe '#challenge!' do
    context '成功した場合(randを0.0に固定)' do
      it '報酬金と素材が付与され、結果に反映される' do
        service = described_class.new(adventurer, 'shallow_cave') # reward: 100~300円, material: deep_scale 1~2個
        allow(service).to receive(:rand).with(no_args).and_return(0.0)
        allow(service).to receive(:rand).with(100..300).and_return(250)
        allow(service).to receive(:rand).with(1..2).and_return(2)

        result = service.challenge!

        expect(result.success).to be true
        expect(result.reward_money).to eq(250)
        expect(result.material_name).to eq('深海の鱗')
        expect(result.material_count).to eq(2)
        expect(user.reload.balance).to eq(250)
        expect(MaterialInventory.find_by(user:, material_key: 'deep_scale').quantity).to eq(2)
        expect(adventurer.reload.challenges_today).to eq(1)
      end
    end

    context '失敗した場合(randを0.999に固定)' do
      it '報酬は付与されず、balanceも変わらないが挑戦回数は消費される' do
        service = described_class.new(adventurer, 'shallow_cave')
        allow(service).to receive(:rand).with(no_args).and_return(0.999)

        result = service.challenge!

        expect(result.success).to be false
        expect(result.reward_money).to eq(0)
        expect(result.material_name).to be_nil
        expect(user.reload.balance).to eq(0)
        expect(MaterialInventory.find_by(user:, material_key: 'deep_scale')).to be_nil
        expect(adventurer.reload.challenges_today).to eq(1)
      end
    end
  end

  context '存在しないステージキーを指定した場合' do
    it '初期化時にエラーになる' do
      expect { described_class.new(adventurer, 'unknown_stage') }.to raise_error(ArgumentError, /ステージが見つかりません/)
    end
  end

  context '本日の挑戦回数が上限(3回)に達している場合' do
    before { adventurer.update!(last_challenge_date: Date.current, challenges_today: 3) }

    it 'エラーになり、挑戦回数も増えない' do
      expect { described_class.challenge!(adventurer, 'shallow_cave') }
        .to raise_error(ArgumentError, /本日の挑戦回数/)
      expect(adventurer.reload.challenges_today).to eq(3)
    end
  end

  context '本日の挑戦回数が上限未満の場合' do
    before { adventurer.update!(last_challenge_date: Date.current, challenges_today: 2) }

    it '挑戦でき、挑戦回数が1増える' do
      described_class.challenge!(adventurer, 'shallow_cave')
      expect(adventurer.reload.challenges_today).to eq(3)
    end
  end
end
