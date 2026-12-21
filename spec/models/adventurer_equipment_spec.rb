require 'rails_helper'

RSpec.describe AdventurerEquipment do
  let(:user) { create(:user, balance: 1_000, credit_point: 1_000) }
  let(:adventurer) { create(:adventurer, user:) }

  describe '.purchase!' do
    context '所持金・信用ポイントともに足りている場合' do
      it '残高・信用ポイントが減り、装備が1つ作られる' do
        described_class.purchase!(adventurer, 'wooden_sword') # price: 300, credit_point_cost: 200(power10×20)
        expect(user.reload.balance).to eq(700)
        expect(user.credit_point).to eq(800)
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

    context '信用ポイントが不足している場合' do
      it 'エラーになり、残高も装備も変わらない' do
        user.update!(credit_point: 5) # wooden_swordのcredit_point_cost(200)未満
        expect { described_class.purchase!(adventurer, 'wooden_sword') }
          .to raise_error(ArgumentError, /信用ポイントが不足しています/)
        expect(user.reload.balance).to eq(1_000)
        expect(user.credit_point).to eq(5)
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
    # scorching_blade(蔦穿ちの大剣)の素材: scorching_shard x5 + flame_sword(蔦纏いの剣)1つ + credit_point 700pt(power35×20)
    context '特別な素材・下位装備・信用ポイントすべて足りている場合' do
      it 'すべてが消費され、装備が1つ作られる' do
        MaterialInventory.add!(user, 'scorching_shard', 5)
        flame_sword = create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon')

        described_class.craft!(adventurer, 'scorching_blade')

        expect(MaterialInventory.find_by(user:, material_key: 'scorching_shard').quantity).to eq(0)
        expect(user.reload.credit_point).to eq(300) # 1000 - 700
        expect(AdventurerEquipment.exists?(flame_sword.id)).to be false
        expect(adventurer.adventurer_equipments.where(equipment_key: 'scorching_blade').count).to eq(1)
      end
    end

    context '信用ポイントが不足している場合' do
      it 'エラーになり、素材も下位装備も消費されない' do
        user.update!(credit_point: 10) # scorching_bladeのcredit_point_cost(700)未満
        MaterialInventory.add!(user, 'scorching_shard', 5)
        flame_sword = create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon')

        expect { described_class.craft!(adventurer, 'scorching_blade') }
          .to raise_error(ArgumentError, /信用ポイントが不足しています/)
        expect(MaterialInventory.find_by(user:, material_key: 'scorching_shard').quantity).to eq(5)
        expect(AdventurerEquipment.exists?(flame_sword.id)).to be true
        expect(adventurer.adventurer_equipments.where(equipment_key: 'scorching_blade').count).to eq(0)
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
          .to raise_error(ArgumentError, /蔦纏いの剣.*必要です/)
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
