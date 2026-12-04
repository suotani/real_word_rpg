# 信用ポイントで特典を交換した履歴。(user_id, benefit_key)の一意制約で二重交換を防ぐ。
class CreditBenefitRedemption < ApplicationRecord
  belongs_to :user

  validates :benefit_key, presence: true, uniqueness: { scope: :user_id }
  validates :points_spent, numericality: { greater_than: 0 }

  def benefit
    CreditBenefit.find_by_key(benefit_key)
  end
end
