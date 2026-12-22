require 'rails_helper'

RSpec.describe 'Admin::EquipmentPixelArts', type: :request do
  let(:admin) { create(:user, admin: true) }
  let(:non_admin) { create(:user, admin: false) }
  let(:wooden_sword) { EquipmentMaster.find_by_key('wooden_sword') }

  describe 'GET /admin/equipment_pixel_arts' do
    it '管理者は一覧を閲覧できる' do
      sign_in admin
      get admin_equipment_pixel_arts_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(wooden_sword.name)
    end

    it '管理者でなければリダイレクトされる' do
      sign_in non_admin
      get admin_equipment_pixel_arts_path
      expect(response).to redirect_to(root_path)
    end
  end

  describe 'GET /admin/equipment_pixel_arts/:id/edit' do
    it '編集画面にドット絵のグリッドデータが埋め込まれる' do
      sign_in admin
      get edit_admin_equipment_pixel_art_path(wooden_sword)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('pixel-grid-canvas')
    end
  end

  describe 'PATCH /admin/equipment_pixel_arts/:id' do
    it 'pixel_gridを更新できる' do
      sign_in admin
      new_grid = (['F' * 16] * 16).join("\n")
      patch admin_equipment_pixel_art_path(wooden_sword), params: { equipment_master: { pixel_grid: new_grid } }
      expect(response).to redirect_to(edit_admin_equipment_pixel_art_path(wooden_sword))
      expect(wooden_sword.reload.pixel_grid).to eq(new_grid)
    end

    it '空のpixel_gridでは更新に失敗する' do
      sign_in admin
      original = wooden_sword.pixel_grid
      patch admin_equipment_pixel_art_path(wooden_sword), params: { equipment_master: { pixel_grid: '' } }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(wooden_sword.reload.pixel_grid).to eq(original)
    end

    it 'custom_palette(JSON文字列)を更新できる' do
      sign_in admin
      patch admin_equipment_pixel_art_path(wooden_sword),
            params: { equipment_master: { pixel_grid: wooden_sword.pixel_grid, custom_palette: { '1' => '#abcdef' }.to_json } }
      expect(response).to redirect_to(edit_admin_equipment_pixel_art_path(wooden_sword))
      expect(wooden_sword.reload.custom_palette).to eq('1' => '#abcdef')
    end

    it '不正なJSONのcustom_paletteは無視される(pixel_gridの更新自体は成功する)' do
      sign_in admin
      new_grid = (['F' * 16] * 16).join("\n")
      patch admin_equipment_pixel_art_path(wooden_sword),
            params: { equipment_master: { pixel_grid: new_grid, custom_palette: 'not json' } }
      expect(response).to redirect_to(edit_admin_equipment_pixel_art_path(wooden_sword))
      expect(wooden_sword.reload.pixel_grid).to eq(new_grid)
    end
  end
end
