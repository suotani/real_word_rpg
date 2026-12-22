# 冒険者の装備マスタ(DBテーブル管理。/admin/resources/equipment_masterの汎用CRUDで
# デプロイ無しに装備を追加・編集できる)。
# slot: 'weapon'(武器、elementを持つ) / 'armor'(防具、elementを持つ)
# price: 購入可能な装備はここに価格(円、User.balanceで購入)。クラフト専用装備はnil
# material_key / material_count: クラフトに必要な特別な素材(MaterialInventory)。購入専用装備はnil
# required_equipment_key: クラフトの素材として追加で消費する下位装備(AdventurerEquipmentの個体を1つ破壊する)。
#   特別な素材と合わせて両方が必要。購入専用装備はnil
#
# 属性(element)は店舗経済の商品カテゴリ(食材・工作材料等)にちなみ、植物/肉/電子部品の3種(+無属性)。
# 「ベース素材(金属・木材・布)」は装備名のフレーバーに留め、データ上は専用の列を持たない。
# tier1(購入、無属性)をrequired_equipment_keyとして消費し、属性素材(material_key、ステージ報酬)を
# 加えてクラフトするとtier2の属性付き装備になる、という既存のクラフト機構だけで表現する。
#
# tier: 表示用の段階(1〜3)。purchasable?/craftable?/required_equipment_keyの組み合わせから
#   機械的に導出もできるが、画面にそのまま出す表記として持たせておく。
#   tier1=購入可能な無属性のベース、tier2=tier1+属性素材でクラフト、tier3=tier2+フェーズ2の属性素材でクラフト
#
# pixel_grid: ドット絵の見た目を各レコードが直接持つ(位置+色のテキストグリッド、後述)。
#   /admin/equipment_pixel_arts(管理者メニュー「装備ドット絵エディタ」)で、クリックで塗れる
#   簡易エディタ+リアルタイム描画を使ってデプロイ無しに編集できる
class EquipmentMaster < ApplicationRecord
  SLOTS = %w[weapon armor].freeze

  # 信用ポイントコスト = power × この係数。power単体(8〜50)だと信用ポイント特典
  # (例: 借入上限上昇1,000pt)に対して桁違いに安く、実質無視できる額になってしまうため、
  # 装備の強さに応じて経済的に意味のある負荷になるよう倍率をかける
  CREDIT_POINT_COST_MULTIPLIER = 20

  ELEMENTS = {
    'plant'      => '植物',
    'meat'       => '肉',
    'electronic' => '電子部品',
    'none'       => '無'
  }.freeze

  # ドット絵(見た目)は、位置(座標)と色のテキストグリッド(1文字=1マス、改行区切りの文字列を
  # pixel_gridカラムにそのまま保存)として持たせ、表示時にCSSのbox-shadowへ変換して描く
  # (画像ファイル・SVG不要、design/pixel_art_preview.htmlで検証済みの方式)。記号の意味:
  #   '.' 空
  #   'F' 塗り色。elementに応じてELEMENT_COLORSから選ばれる(同じ絵でも属性ごとに色だけ変わる)
  #   'O' 輪郭 / 'A' ガード・ベルト等の差し色 / 'H' 柄・持ち手 / 'W' 切っ先のハイライト(固定色)
  #   '1'〜'6' カスタムスロット。custom_palette列(json、レコードごと)で自由な色を割り当てられる
  #   (エディタのカラーピッカーで設定。プリセットの色数だけでは足りない場合に使う)
  PIXEL_ART_BASE_PALETTE = {
    'O' => '#2b2b2b',
    'A' => '#d9a441',
    'H' => '#6d4c41',
    'W' => '#ffffff'
  }.freeze

  # カスタムスロット('1'〜'6')のデフォルト色。custom_paletteが空の新規レコードで
  # エディタに表示する初期値(保存されるまではDBには反映されない)
  CUSTOM_PALETTE_DEFAULTS = {
    '1' => '#e74c3c',
    '2' => '#e67e22',
    '3' => '#f1c40f',
    '4' => '#2ecc71',
    '5' => '#3498db',
    '6' => '#9b59b6'
  }.freeze

  ELEMENT_COLORS = {
    'plant'      => '#5fa968',
    'meat'       => '#b25444',
    'electronic' => '#4f8fd1',
    'none'       => '#9aa7ad'
  }.freeze

  # エディタの「テンプレートから始める」用の下絵(編集後はレコードごとに別の絵になってよい)。
  # キーはテンプレート名であり、EquipmentMasterのデータとしては持たない(保存時にpixel_gridへ
  # コピーされるだけの、あくまで編集開始時の下敷き)
  PIXEL_ART_TEMPLATES = {
    'sword' => [
      '.......WW.......',
      '.......FF.......',
      '......OFFO......',
      '......OFFO......',
      '......OFFO......',
      '......OFFO......',
      '......OFFO......',
      '......OFFO......',
      '......OFFO......',
      '...AAAAAAAAAA...',
      '......OHHO......',
      '......OHHO......',
      '......OHHO......',
      '......OHHO......',
      '......AAAA......',
      '................'
    ].join("\n").freeze,
    'greatsword' => [
      '.......WW.......',
      '......FFFF......',
      '.....OFFFFO.....',
      '.....OFFFFO.....',
      '.....OFFFFO.....',
      '.....OFFFFO.....',
      '.....OFFFFO.....',
      '.....OFFFFO.....',
      '.....OFFFFO.....',
      '..AAAAAAAAAAAA..',
      '.....OHHHHO.....',
      '.....OHHHHO.....',
      '.....OHHHHO.....',
      '.....OHHHHO.....',
      '......AAAA......',
      '................'
    ].join("\n").freeze,
    'axe' => [
      '........OO......',
      '.......OFFFFO...',
      '.......HHFFFFO..',
      '.......HHFFFFFO.',
      '.......HHFFFFO..',
      '.......HHO......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......OO.......'
    ].join("\n").freeze,
    'spear' => [
      '.......WW.......',
      '......FFFF......',
      '.......FF.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.....AAAAAA.....',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......HH.......',
      '.......OO.......'
    ].join("\n").freeze,
    'robe' => [
      '......FFFF......',
      '......FFFF......',
      '.....FFFFFF.....',
      '.....FFFFFF.....',
      '....FFFFFFFF....',
      '....FFFFFFFF....',
      '....FFFFFFFF....',
      '....AAAAAAAA....',
      '...FFFFFFFFFF...',
      '...FFFFFFFFFF...',
      '..FFFFFFFFFFFF..',
      '..FFFFFFFFFFFF..',
      '..FFFFFFFFFFFF..',
      '..FFFFFFFFFFFF..',
      '..OOOOOOOOOOOO..',
      '................'
    ].join("\n").freeze,
    'armor' => [
      '...FFF....FFF...',
      '...FFF....FFF...',
      '....FFFOFFFF....',
      '....FFFOFFFF....',
      '....FFFOFFFF....',
      '....FFFOFFFF....',
      '....FFFOFFFF....',
      '....FFFOFFFF....',
      '....FFFOFFFF....',
      '....FFFOFFFF....',
      '....AAAAAAAA....',
      '...OFFFFFFFFO...',
      '...OFFFFFFFFO...',
      '...OFFFFFFFFO...',
      '...OOOOOOOOOO...',
      '................'
    ].join("\n").freeze,
    'blank' => (['.' * 16] * 16).join("\n").freeze
  }.freeze

  # 初期データ(rake equipment_masters:seed、およびテストスイート起動時に投入される)。
  # 既存キーは属性を上書き更新するだけで、ここに増やした行が新しい装備として追加される。
  SEED_DATA = [
    # --- 武器 tier1(購入可能、無属性のベース装備) ---
    { key: 'wooden_sword',  name: '木の剣',     slot: 'weapon', element: 'none', power: 10, price: 300, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['sword'] },
    { key: 'flame_sword',   name: '蔦纏いの剣', slot: 'weapon', element: 'plant',      power: 18, price: 1200, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['sword'] },
    { key: 'aqua_sword',    name: '牙裂きの剣', slot: 'weapon', element: 'meat',       power: 18, price: 1200, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['sword'] },
    { key: 'thunder_sword', name: '電磁の剣',   slot: 'weapon', element: 'electronic', power: 18, price: 1200, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['sword'] },
    { key: 'ice_sword',     name: '鋼の剣',     slot: 'weapon', element: 'none',       power: 18, price: 1200, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['sword'] },
    # --- 武器 tier2(クラフト専用、属性素材+tier1の下位武器が必要) ---
    { key: 'deep_spear',      name: '牙砕きの大槍',     slot: 'weapon', element: 'meat',       power: 35, price: nil, tier: 2, pixel_grid: PIXEL_ART_TEMPLATES['spear'],
      material_key: 'deep_scale',      material_count: 5, required_equipment_key: 'aqua_sword' },
    { key: 'scorching_blade', name: '蔦穿ちの大剣',     slot: 'weapon', element: 'plant',      power: 35, price: nil, tier: 2, pixel_grid: PIXEL_ART_TEMPLATES['greatsword'],
      material_key: 'scorching_shard', material_count: 5, required_equipment_key: 'flame_sword' },
    { key: 'thunder_axe',     name: '電磁の両手斧',     slot: 'weapon', element: 'electronic', power: 35, price: nil, tier: 2, pixel_grid: PIXEL_ART_TEMPLATES['axe'],
      material_key: 'thunder_crystal', material_count: 5, required_equipment_key: 'thunder_sword' },
    # --- 武器 tier3(クラフト専用、フェーズ2の属性素材+tier2の武器が必要) ---
    { key: 'fang_lance',        name: '魔獣喰らいの大槍',   slot: 'weapon', element: 'meat',       power: 50, price: nil, tier: 3, pixel_grid: PIXEL_ART_TEMPLATES['spear'],
      material_key: 'beast_fang',   material_count: 5, required_equipment_key: 'deep_spear' },
    { key: 'thorn_greatsword',  name: '古代樹の大剣',       slot: 'weapon', element: 'plant',      power: 50, price: nil, tier: 3, pixel_grid: PIXEL_ART_TEMPLATES['greatsword'],
      material_key: 'ancient_seed', material_count: 5, required_equipment_key: 'scorching_blade' },
    { key: 'core_axe',          name: '精密稼働の両手斧',   slot: 'weapon', element: 'electronic', power: 50, price: nil, tier: 3, pixel_grid: PIXEL_ART_TEMPLATES['axe'],
      material_key: 'precision_core', material_count: 5, required_equipment_key: 'thunder_axe' },

    # --- 防具 tier1(購入可能、無属性のベース装備) ---
    { key: 'cloth_robe',       name: '布の服',         slot: 'armor', element: 'none', power: 8,  price: 300, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['robe'] },
    { key: 'leather_armor',    name: '革の鎧',         slot: 'armor', element: 'none', power: 15, price: 800, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['armor'] },
    { key: 'iron_armor',       name: '鉄の鎧',         slot: 'armor', element: 'none', power: 22, price: 1800, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['armor'] },
    { key: 'adventurer_cloak', name: '冒険者のマント', slot: 'armor', element: 'none', power: 12, price: 500, tier: 1, pixel_grid: PIXEL_ART_TEMPLATES['robe'] },
    # --- 防具 tier2(クラフト専用、属性素材+tier1の下位防具(鉄の鎧)が必要) ---
    { key: 'scale_armor',    name: '牙飾りの鎧',   slot: 'armor', element: 'meat',       power: 32, price: nil, tier: 2, pixel_grid: PIXEL_ART_TEMPLATES['armor'],
      material_key: 'deep_scale',      material_count: 5, required_equipment_key: 'iron_armor' },
    { key: 'volcanic_armor', name: '蔦纏いの鎧',   slot: 'armor', element: 'plant',      power: 32, price: nil, tier: 2, pixel_grid: PIXEL_ART_TEMPLATES['armor'],
      material_key: 'scorching_shard', material_count: 5, required_equipment_key: 'iron_armor' },
    { key: 'thunder_mail',   name: '電子装甲の鎧', slot: 'armor', element: 'electronic', power: 32, price: nil, tier: 2, pixel_grid: PIXEL_ART_TEMPLATES['armor'],
      material_key: 'thunder_crystal', material_count: 5, required_equipment_key: 'iron_armor' },
    # --- 防具 tier3(クラフト専用、フェーズ2の属性素材+tier2の防具が必要) ---
    { key: 'fang_plate',  name: '魔獣喰らいの鎧', slot: 'armor', element: 'meat',       power: 45, price: nil, tier: 3, pixel_grid: PIXEL_ART_TEMPLATES['armor'],
      material_key: 'beast_fang',   material_count: 5, required_equipment_key: 'scale_armor' },
    { key: 'thorn_plate', name: '古代樹の鎧',     slot: 'armor', element: 'plant',      power: 45, price: nil, tier: 3, pixel_grid: PIXEL_ART_TEMPLATES['armor'],
      material_key: 'ancient_seed', material_count: 5, required_equipment_key: 'volcanic_armor' },
    { key: 'core_plate',  name: '精密稼働の鎧',   slot: 'armor', element: 'electronic', power: 45, price: nil, tier: 3, pixel_grid: PIXEL_ART_TEMPLATES['armor'],
      material_key: 'precision_core', material_count: 5, required_equipment_key: 'thunder_mail' }
  ].freeze

  validates :key, presence: true, uniqueness: true
  validates :name, presence: true
  validates :slot, presence: true, inclusion: { in: SLOTS }
  validates :element, presence: true, inclusion: { in: ELEMENTS.keys }
  validates :pixel_grid, presence: true
  validates :tier, presence: true, inclusion: { in: [1, 2, 3] }
  validates :power, presence: true, numericality: { greater_than: 0 }
  validates :material_count, numericality: { greater_than: 0 }, allow_nil: true
  validate :material_fields_present_together
  validate :required_equipment_must_exist
  validate :custom_palette_must_be_valid

  # 既存キーは属性を上書き更新し、無ければ新規作成する(rake equipment_masters:seed、
  # およびテストスイート起動時の投入で共用)
  def self.seed_defaults!
    SEED_DATA.each do |attrs|
      record = find_or_initialize_by(key: attrs[:key])
      record.update!(attrs.except(:key))
    end
  end

  def self.find_by_key(key)
    find_by(key: key)
  end

  def purchasable?
    price.present?
  end

  def craftable?
    material_key.present?
  end

  def required_equipment
    EquipmentMaster.find_by_key(required_equipment_key)
  end

  # 購入・クラフトに必要な信用ポイント(credit_point)。強い装備ほど多く必要
  def credit_point_cost
    power * CREDIT_POINT_COST_MULTIPLIER
  end

  def element_label
    ELEMENTS.fetch(element, element)
  end

  def tier_label
    "ティア#{tier}"
  end

  def pixel_grid_lines
    pixel_grid.to_s.split("\n")
  end

  def sprite_cols
    pixel_grid_lines.map(&:length).max.to_i
  end

  def sprite_rows
    pixel_grid_lines.length
  end

  # 'F'(elementで決まる)+固定パレット+このレコード固有のcustom_palette(カスタムスロット
  # '1'〜'6')を合成した、実際に使える記号→色の対応表
  def effective_palette
    PIXEL_ART_BASE_PALETTE
      .merge('F' => ELEMENT_COLORS.fetch(element, ELEMENT_COLORS['none']))
      .merge(custom_palette)
  end

  # ドット絵をCSSのbox-shadowへ変換する。'F'(塗り色)だけelementに応じて変わり、
  # 固定パレット(輪郭・差し色・持ち手・ハイライト)は常に同じ色、カスタムスロットは
  # レコードごとのcustom_paletteで自由に決まる
  def pixel_box_shadow(pixel_size: 10)
    palette = effective_palette

    shadows = []
    pixel_grid_lines.each_with_index do |row, y|
      row.each_char.with_index do |ch, x|
        next if ch == '.'

        color = palette[ch]
        next unless color

        shadows << "#{x * pixel_size}px #{y * pixel_size}px 0 #{color}"
      end
    end
    shadows.join(', ')
  end

  private

  def material_fields_present_together
    return if material_key.present? == material_count.present?

    errors.add(:base, '素材キーと必要個数はどちらも指定するか、どちらも空にしてください')
  end

  def required_equipment_must_exist
    return if required_equipment_key.blank?
    return if self.class.exists?(key: required_equipment_key)

    errors.add(:required_equipment_key, 'に該当する装備が見つかりません')
  end

  HEX_COLOR = /\A#[0-9a-fA-F]{6}\z/

  def custom_palette_must_be_valid
    unless custom_palette.is_a?(Hash)
      errors.add(:custom_palette, 'はハッシュ形式である必要があります')
      return
    end

    custom_palette.each do |symbol, color|
      unless symbol.is_a?(String) && symbol.match?(/\A[1-6]\z/)
        errors.add(:custom_palette, "のキー「#{symbol}」は1〜6の数字である必要があります")
      end
      unless color.is_a?(String) && color.match?(HEX_COLOR)
        errors.add(:custom_palette, "の色「#{color}」は#RRGGBB形式である必要があります")
      end
    end
  end
end
