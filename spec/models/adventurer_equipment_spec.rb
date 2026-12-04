require 'rails_helper'

RSpec.describe AdventurerEquipment do
  let(:user) { create(:user, balance: 1_000) }
  let(:adventurer) { create(:adventurer, user:) }

  describe '.purchase!' do
    context '所持金が足りている場合' do
      it '残高が減り、装備が1つ作られる' do
        described_class.purchase!(adventurer, 'wooden_sword') # price: 300
        expect(user.reload.balance).to eq(700)
        expect(adventurer.adventurer_equipments.count).to eq(1)
        expect(adventurer.adventurer_equipments.first.slot).to eq('weapon')
      end
    end

    context '所持金が不足している場合' do
      it 'エラーになり、装備は作られない' do
        expect { described_class.purchase!(adventurer, 'iron_armor') } # price: 1800
          .to raise_error(ArgumentError, /所持金が不足しています/)
        expect(user.reload.balance).to eq(1_000)
        expect(adventurer.adventurer_equipments.count).to eq(0)
      end
    end

    context 'クラフト専用装備を購入しようとした場合' do
      it 'エラーになる' do
        expect { described_class.purchase!(adventurer, 'scorching_blade') }
          .to raise_error(ArgumentError, /購入できません/)
      end
    end
  end

  describe '.craft!' do
    context '素材が足りている場合' do
      it '素材が消費され、装備が1つ作られる' do
        MaterialInventory.add!(user, 'scorching_shard', 5)
        described_class.craft!(adventurer, 'scorching_blade') # material_count: 5
        expect(MaterialInventory.find_by(user:, material_key: 'scorching_shard').quantity).to eq(0)
        expect(adventurer.adventurer_equipments.count).to eq(1)
      end
    end

    context '素材が不足している場合' do
      it 'エラーになり、装備は作られない' do
        MaterialInventory.add!(user, 'scorching_shard', 2)
        expect { described_class.craft!(adventurer, 'scorching_blade') }
          .to raise_error(ArgumentError, /素材が不足しています/)
        expect(adventurer.adventurer_equipments.count).to eq(0)
      end
    end

    context '購入専用装備をクラフトしようとした場合' do
      it 'エラーになる' do
        expect { described_class.craft!(adventurer, 'wooden_sword') }
          .to raise_error(ArgumentError, /クラフトできません/)
      end
    end
  end

  describe '#equip!' do
    it '同じスロットの他の装備が外れ、指定した装備だけがequippedになる' do
      sword = create(:adventurer_equipment, adventurer:, equipment_key: 'wooden_sword', slot: 'weapon', equipped: true)
      new_sword = create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon', equipped: false)

      new_sword.equip!

      expect(sword.reload.equipped).to be false
      expect(new_sword.reload.equipped).to be true
    end

    it '別スロットの装備には影響しない' do
      armor = create(:adventurer_equipment, adventurer:, equipment_key: 'cloth_robe', slot: 'armor', equipped: true)
      sword = create(:adventurer_equipment, adventurer:, equipment_key: 'wooden_sword', slot: 'weapon', equipped: false)

      sword.equip!

      expect(armor.reload.equipped).to be true
      expect(sword.reload.equipped).to be true
    end
  end
end
