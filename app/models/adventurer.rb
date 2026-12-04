# 冒険者システムの主役。CharactorとUser.balanceを共有する以外は無関係(別システム)。
class Adventurer < ApplicationRecord
  belongs_to :user
  has_many :adventurer_equipments, dependent: :destroy
  has_many :adventure_logs, dependent: :destroy

  validates :name, presence: true

  def equipped(slot)
    adventurer_equipments.find_by(slot: slot, equipped: true)
  end

  # 装備中の武器・防具のpowerを、武器はステージの属性相性(弱点1.5倍/耐性0.5倍)を掛けた上で合計する
  def total_power(stage)
    weapon = equipped('weapon')
    armor = equipped('armor')

    weapon_power = weapon ? weapon.master.power * stage.element_multiplier(weapon.master.element) : 0
    armor_power = armor ? armor.master.power : 0

    weapon_power + armor_power
  end
end
