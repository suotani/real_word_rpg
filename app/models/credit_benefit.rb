# 信用ポイントで交換できる特典のマスタ(ActiveHash、DBテーブルなし。Categoryと同じパターン)。
# 1特典 = 1ユーザー1回のみ交換可能(CreditBenefitRedemptionで重複をガード)。
class CreditBenefit < ActiveHash::Base
  self.data = [
    { id: 1, key: 'max_loan_up', name: '借入上限+50,000円', cost_points: 1_000, max_loan_bonus: 50_000 }
  ]

  def self.find_by_key(key)
    find_by(key: key)
  end
end
