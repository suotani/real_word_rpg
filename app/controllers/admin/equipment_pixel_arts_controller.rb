# 管理者メニュー「装備ドット絵エディタ」。EquipmentMaster#pixel_gridを、クリックで塗れる
# 簡易エディタ+リアルタイム描画(JS、design/pixel_art_preview.htmlと同じ方式)で
# デプロイ無しに編集できるようにする。他の属性(name/price等)は既存の汎用CRUD
# (/admin/resources/equipment_master)で編集する。
class Admin::EquipmentPixelArtsController < Admin::ApplicationController
  before_action :set_equipment_master, only: [:edit, :update]

  def index
    @equipment_masters = EquipmentMaster.order(:slot, :tier, :key)
  end

  def edit
    set_editor_locals
  end

  def update
    if @equipment_master.update(equipment_master_params)
      redirect_to edit_admin_equipment_pixel_art_path(@equipment_master), notice: '保存しました'
    else
      flash.now[:alert] = @equipment_master.errors.full_messages.join('、')
      set_editor_locals
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_equipment_master
    @equipment_master = EquipmentMaster.find(params[:id])
  end

  def set_editor_locals
    @custom_palette = EquipmentMaster::CUSTOM_PALETTE_DEFAULTS.merge(@equipment_master.custom_palette)
    @palette = EquipmentMaster::PIXEL_ART_BASE_PALETTE
                 .merge('F' => EquipmentMaster::ELEMENT_COLORS.fetch(@equipment_master.element, EquipmentMaster::ELEMENT_COLORS['none']))
                 .merge(@custom_palette)
    @palette_labels = { '.' => '消す(無地)', 'F' => "塗り色(#{@equipment_master.element_label})",
                         'O' => '輪郭', 'A' => '差し色', 'H' => '持ち手', 'W' => 'ハイライト' }
    @templates = EquipmentMaster::PIXEL_ART_TEMPLATES.transform_values { |v| v.split("\n") }
  end

  def equipment_master_params
    attrs = params.require(:equipment_master).permit(:pixel_grid).to_h
    attrs['custom_palette'] = parsed_custom_palette
    attrs
  end

  def parsed_custom_palette
    raw = params.dig(:equipment_master, :custom_palette)
    return {} if raw.blank?

    JSON.parse(raw)
  rescue JSON::ParserError
    {}
  end
end
