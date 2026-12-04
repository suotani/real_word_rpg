# ユーザーが所持する「特別な素材」の個数(ステージごとに固有、material_keyで区別)。
class MaterialInventory < ApplicationRecord
  belongs_to :user

  validates :material_key, presence: true
  validates :quantity, numericality: { greater_than_or_equal_to: 0 }

  def self.add!(user, material_key, count)
    inventory = find_or_create_by!(user: user, material_key: material_key)
    inventory.increment!(:quantity, count)
  end

  def self.consume!(user, material_key, count)
    inventory = find_by(user: user, material_key: material_key)
    raise ArgumentError, '素材が不足しています' if inventory.nil? || inventory.quantity < count

    inventory.decrement!(:quantity, count)
  end
end
