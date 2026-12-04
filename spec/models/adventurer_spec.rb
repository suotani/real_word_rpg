require 'rails_helper'

RSpec.describe Adventurer do
  subject(:adventurer) { create(:adventurer) }
  let(:stage) { StageMaster.find_by_key('shallow_cave') } # weak: fire, resist: water, difficulty: 20

  describe '#total_power' do
    context '武器が未装備の場合' do
      it '防具のpowerのみが合計される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'cloth_robe', slot: 'armor', equipped: true)
        expect(adventurer.total_power(stage)).to eq(8) # cloth_robeのpower
      end
    end

    context '武器の属性がステージの弱点と一致する場合' do
      it '武器のpowerに1.5倍が適用される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon', equipped: true)
        expect(adventurer.total_power(stage)).to eq(27) # 18 * 1.5
      end
    end

    context '武器の属性がステージの耐性と一致する場合' do
      it '武器のpowerに0.5倍が適用される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'aqua_sword', slot: 'weapon', equipped: true)
        expect(adventurer.total_power(stage)).to eq(9) # 18 * 0.5
      end
    end

    context '武器の属性が弱点・耐性どちらでもない場合' do
      it '武器のpowerがそのまま適用される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'wooden_sword', slot: 'weapon', equipped: true)
        expect(adventurer.total_power(stage)).to eq(10)
      end
    end

    context '武器・防具両方が装備されている場合' do
      it '両方のpowerが合計される(属性補正は武器のみ)' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon', equipped: true)
        create(:adventurer_equipment, adventurer:, equipment_key: 'leather_armor', slot: 'armor', equipped: true)
        expect(adventurer.total_power(stage)).to eq(27 + 15)
      end
    end

    context '未装備の在庫があっても加算されない場合' do
      it 'equipped: falseの装備は無視される' do
        create(:adventurer_equipment, adventurer:, equipment_key: 'flame_sword', slot: 'weapon', equipped: false)
        expect(adventurer.total_power(stage)).to eq(0)
      end
    end
  end
end
