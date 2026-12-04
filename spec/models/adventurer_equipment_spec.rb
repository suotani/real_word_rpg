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
    # scorching_blade(灼熱の大剣)の素材: scorching_shard x5 + flame_sword(火炎の剣)1つ
    context '特別な素材・下位装備ともに足りている場合' do
      it '両方が消費され、装備が1つ作られる' do
        MaterialInventory.add!(user, 'scorching_shard', 5)
        flame_sword = create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon')

        described_class.craft!(adventurer, 'scorching_blade')

        expect(MaterialInventory.find_by(user:, material_key: 'scorching_shard').quantity).to eq(0)
        expect(AdventurerEquipment.exists?(flame_sword.id)).to be false
        expect(adventurer.adventurer_equipments.where(equipment_key: 'scorching_blade').count).to eq(1)
      end
    end

    context '特別な素材が不足している場合' do
      it 'エラーになり、装備も下位装備も消費されない' do
        MaterialInventory.add!(user, 'scorching_shard', 2)
        flame_sword = create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon')

        expect { described_class.craft!(adventurer, 'scorching_blade') }
          .to raise_error(ArgumentError, /素材が不足しています/)
        expect(AdventurerEquipment.exists?(flame_sword.id)).to be true
        expect(adventurer.adventurer_equipments.where(equipment_key: 'scorching_blade').count).to eq(0)
      end
    end

    context '下位装備(flame_sword)を所持していない場合' do
      it 'エラーになり、素材も消費されない' do
        MaterialInventory.add!(user, 'scorching_shard', 5)

        expect { described_class.craft!(adventurer, 'scorching_blade') }
          .to raise_error(ArgumentError, /火炎の剣.*必要です/)
        expect(MaterialInventory.find_by(user:, material_key: 'scorching_shard').quantity).to eq(5)
        expect(adventurer.adventurer_equipments.where(equipment_key: 'scorching_blade').count).to eq(0)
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
