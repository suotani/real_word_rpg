# 冒険者が所持する装備の個体(購入 or クラフトで1行作られる)。
# slotはEquipmentMaster#slotをcreate時に転記したもの(同スロットの装備変更時の検索を単純にするため)。
class AdventurerEquipment < ApplicationRecord
  belongs_to :adventurer

  validates :equipment_key, presence: true
  validates :slot, inclusion: { in: EquipmentMaster::SLOTS }

  # 購入(User.balanceと信用ポイントの両方を消費する)
  def self.purchase!(adventurer, equipment_key)
    master = EquipmentMaster.find_by_key(equipment_key)
    raise ArgumentError, '装備が見つかりません' unless master
    raise ArgumentError, 'この装備は購入できません' unless master.purchasable?

    user = adventurer.user
    raise ArgumentError, '所持金が不足しています' unless user.afford?(master.price)
    raise ArgumentError, "信用ポイントが不足しています（必要: #{master.credit_point_cost}pt）" if user.credit_point < master.credit_point_cost

    ActiveRecord::Base.transaction do
      user.deduct!(master.price)
      user.decrement!(:credit_point, master.credit_point_cost)
      adventurer.adventurer_equipments.create!(equipment_key: master.key, slot: master.slot)
    end
  end

  # クラフト(特別な素材・信用ポイントに加えて、下位装備(required_equipment_key)の所持個体を1つ消費する)
  def self.craft!(adventurer, equipment_key)
    master = EquipmentMaster.find_by_key(equipment_key)
    raise ArgumentError, '装備が見つかりません' unless master
    raise ArgumentError, 'この装備はクラフトできません' unless master.craftable?

    user = adventurer.user
    raise ArgumentError, "信用ポイントが不足しています（必要: #{master.credit_point_cost}pt）" if user.credit_point < master.credit_point_cost

    required_material = nil
    if master.required_equipment_key.present?
      required_material = adventurer.adventurer_equipments.find_by(equipment_key: master.required_equipment_key)
      unless required_material
        raise ArgumentError, "素材として「#{master.required_equipment.name}」が必要です"
      end
    end

    ActiveRecord::Base.transaction do
      MaterialInventory.consume!(user, master.material_key, master.material_count)
      user.decrement!(:credit_point, master.credit_point_cost)
      required_material&.destroy!
      adventurer.adventurer_equipments.create!(equipment_key: master.key, slot: master.slot)
    end
  end

  def master
    EquipmentMaster.find_by_key(equipment_key)
  end

  # 同じスロットの他の装備を外し、この装備だけをequipped: trueにする
  def equip!
    ActiveRecord::Base.transaction do
      adventurer.adventurer_equipments.where(slot: slot, equipped: true).update_all(equipped: false)
      update!(equipped: true)
    end
  end
end
