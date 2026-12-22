require 'rails_helper'

RSpec.describe EquipmentMaster do
  describe '#pixel_box_shadow' do
    it '全てのレコードが有効なグリッドを持ち、box-shadowを生成できる' do
      described_class.all.each do |master|
        expect { master.pixel_box_shadow }.not_to raise_error
        expect(master.pixel_box_shadow).not_to be_empty
      end
    end

    it '同じpixel_gridでもelementが違えば色(F)だけが変わる' do
      flame_sword = described_class.find_by_key('flame_sword') # plant
      aqua_sword = described_class.find_by_key('aqua_sword')   # meat
      expect(flame_sword.pixel_grid).to eq(aqua_sword.pixel_grid)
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

  describe '.seed_defaults!' do
    it '初期データが過不足なく登録される' do
      expect(described_class.count).to eq(described_class::SEED_DATA.size)
      expect(described_class.pluck(:key)).to match_array(described_class::SEED_DATA.map { |d| d[:key] })
    end

    it '既存キーは上書き更新され、重複しては作られない' do
      master = described_class.find_by_key('wooden_sword')
      master.update!(power: 999)

      expect { described_class.seed_defaults! }.not_to change(described_class, :count)
      expect(master.reload.power).to eq(10)
    end
  end

  describe 'バリデーション(/admin/resources/EquipmentMasterの汎用CRUDで入力ミスを防ぐ)' do
    let(:valid_attrs) do
      { key: 'test_item', name: 'テスト装備', slot: 'weapon', element: 'none',
        pixel_grid: EquipmentMaster::PIXEL_ART_TEMPLATES['sword'], tier: 1, power: 10, price: 100 }
    end

    it '正常な属性では作成できる' do
      expect(described_class.new(valid_attrs)).to be_valid
    end

    it 'keyが重複していると作成できない' do
      described_class.create!(valid_attrs)
      expect(described_class.new(valid_attrs.merge(name: '別名'))).not_to be_valid
    end

    it '未知のslotでは作成できない' do
      expect(described_class.new(valid_attrs.merge(slot: 'shield'))).not_to be_valid
    end

    it '未知のelementでは作成できない' do
      expect(described_class.new(valid_attrs.merge(element: 'fire'))).not_to be_valid
    end

    it 'pixel_gridが空では作成できない' do
      expect(described_class.new(valid_attrs.merge(pixel_grid: ''))).not_to be_valid
    end

    it 'material_keyだけ指定しmaterial_countを指定しないと作成できない' do
      record = described_class.new(valid_attrs.merge(material_key: 'deep_scale'))
      expect(record).not_to be_valid
      expect(record.errors[:base]).to be_present
    end

    it 'required_equipment_keyが存在しないキーだと作成できない' do
      record = described_class.new(valid_attrs.merge(required_equipment_key: 'no_such_key'))
      expect(record).not_to be_valid
      expect(record.errors[:required_equipment_key]).to be_present
    end

    it 'required_equipment_keyが既存のキーなら作成できる' do
      record = described_class.new(valid_attrs.merge(required_equipment_key: 'wooden_sword'))
      expect(record).to be_valid
    end

    it 'custom_paletteのキーが1〜6の数字でなければ作成できない' do
      record = described_class.new(valid_attrs.merge(custom_palette: { 'x' => '#ff0000' }))
      expect(record).not_to be_valid
      expect(record.errors[:custom_palette]).to be_present
    end

    it 'custom_paletteの色が#RRGGBB形式でなければ作成できない' do
      record = described_class.new(valid_attrs.merge(custom_palette: { '1' => 'red' }))
      expect(record).not_to be_valid
      expect(record.errors[:custom_palette]).to be_present
    end

    it 'custom_paletteが正しい形式なら作成できる' do
      record = described_class.new(valid_attrs.merge(custom_palette: { '1' => '#ff00aa' }))
      expect(record).to be_valid
    end
  end

  describe '#effective_palette / #pixel_box_shadow とcustom_palette' do
    it 'custom_paletteで指定した記号(1〜6)がbox-shadowの色として使われる' do
      master = described_class.create!(
        key: 'custom_palette_test', name: 'カスタムテスト', slot: 'weapon', element: 'none', tier: 1, power: 10, price: 100,
        pixel_grid: "1.......\n........", custom_palette: { '1' => '#123456' }
      )
      expect(master.effective_palette['1']).to eq('#123456')
      expect(master.pixel_box_shadow).to include('#123456')
    end
  end
end
