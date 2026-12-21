require 'rails_helper'

RSpec.describe EquipmentMaster do
  describe '#pixel_box_shadow' do
    it '全てのshapeが有効なグリッドを持ち、box-shadowを生成できる' do
      described_class.all.each do |master|
        expect { master.pixel_box_shadow }.not_to raise_error
        expect(master.pixel_box_shadow).not_to be_empty
      end
    end

    it '同じshapeでもelementが違えば色(F)だけが変わる' do
      flame_sword = described_class.find_by_key('flame_sword') # plant
      aqua_sword = described_class.find_by_key('aqua_sword')   # meat
      expect(flame_sword.shape).to eq(aqua_sword.shape)
      expect(flame_sword.pixel_box_shadow).not_to eq(aqua_sword.pixel_box_shadow)
    end

    it '属性(F)の色はELEMENT_COLORSの値に置き換わる' do
      master = described_class.find_by_key('flame_sword')
      expect(master.pixel_box_shadow).to include(EquipmentMaster::ELEMENT_COLORS['plant'])
    end

    it 'pixel_sizeに応じて座標が変わる' do
      master = described_class.find_by_key('wooden_sword')
      shadow_10 = master.pixel_box_shadow(pixel_size: 10)
      shadow_5 = master.pixel_box_shadow(pixel_size: 5)
      expect(shadow_10).not_to eq(shadow_5)
    end

    it 'グリッドの行数・列数を返す(全shapeで16x16)' do
      master = described_class.find_by_key('wooden_sword')
      expect(master.sprite_cols).to eq(16)
      expect(master.sprite_rows).to eq(16)
    end
  end
end
