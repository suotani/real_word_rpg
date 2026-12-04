require 'rails_helper'

RSpec.describe MaterialInventory do
  let(:user) { create(:user) }

  describe '.add!' do
    it '初回は新規作成される' do
      described_class.add!(user, 'deep_scale', 3)
      expect(described_class.find_by(user:, material_key: 'deep_scale').quantity).to eq(3)
    end

    it '既にある場合は加算される' do
      described_class.add!(user, 'deep_scale', 3)
      described_class.add!(user, 'deep_scale', 2)
      expect(described_class.find_by(user:, material_key: 'deep_scale').quantity).to eq(5)
    end
  end

  describe '.consume!' do
    before { described_class.add!(user, 'deep_scale', 5) }

    it '所持数の範囲内であれば減少する' do
      described_class.consume!(user, 'deep_scale', 3)
      expect(described_class.find_by(user:, material_key: 'deep_scale').quantity).to eq(2)
    end

    it '所持数を超える場合はエラーになる' do
      expect { described_class.consume!(user, 'deep_scale', 6) }.to raise_error(ArgumentError, /不足しています/)
    end

    it '所持していない素材を消費しようとするとエラーになる' do
      expect { described_class.consume!(user, 'unknown_material', 1) }.to raise_error(ArgumentError, /不足しています/)
    end
  end
end
