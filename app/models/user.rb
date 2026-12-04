class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  
  # HTMLADMIN
  has_many :charactors
  has_many :vrs
  has_many :tickets
  has_many :managed_htmls

  # ADVENTURE
  has_many :adventurers
  has_many :material_inventories

  # SHOP
  belongs_to :town, optional: true
  has_many :user_towns
  has_many :towns, through: :user_towns
  has_many :stores
  has_many :stocks
  has_many :sales_logs
  has_many :wholesale_item_requests
  has_many :credit_benefit_redemptions

  MAX_LOAN = 300_000

  validates :name, presence: true, uniqueness: true
  validates :balance, numericality: { greater_than_or_equal_to: 0 }
  validates :loan_amount, numericality: { greater_than_or_equal_to: 0 }
  validates :profit_balance, numericality: { greater_than_or_equal_to: 0 }
  validates :credit_point, numericality: { greater_than_or_equal_to: 0 }

  def afford?(amount)
    balance >= amount
  end

  def deduct!(amount)
    decrement!(:balance, amount)
  end

  def in_debt?
    loan_amount > 0
  end

  # 特典(借入上限上昇)で加算された分を上乗せした実際の借入上限
  def effective_max_loan
    MAX_LOAN + max_loan_bonus
  end

  def remaining_loan_capacity
    effective_max_loan - loan_amount
  end

  def borrow!(amount)
    raise ArgumentError, "借入金額は1円以上を指定してください"           if amount < 1
    raise ArgumentError, "借入可能残枠を超えています（残枠: #{remaining_loan_capacity}円）" if amount > remaining_loan_capacity
    ActiveRecord::Base.transaction do
      increment!(:balance,     amount)
      increment!(:loan_amount, amount)
    end
  end

  # 返済は利益(profit_balance)からのみ可能。返済額と同額の信用ポイントが付与される
  def repay!(amount)
    raise ArgumentError, "返済額が借入残高を超えています" if amount > loan_amount
    raise ArgumentError, "残高が不足しています"          unless afford?(amount)
    raise ArgumentError, "利益が不足しています（利益: #{profit_balance}円）" if amount > profit_balance
    raise ArgumentError, "返済額は1円以上を指定してください" if amount < 1
    ActiveRecord::Base.transaction do
      deduct!(amount)
      decrement!(:loan_amount,     amount)
      decrement!(:profit_balance,  amount)
      increment!(:credit_point,    amount)
    end
  end

  # 信用ポイントで特典を交換する。同じ特典は1ユーザー1回のみ
  def redeem_credit_benefit!(benefit_key)
    benefit = CreditBenefit.find_by_key(benefit_key)
    raise ArgumentError, "特典が見つかりません" unless benefit
    raise ArgumentError, "既に交換済みの特典です" if credit_benefit_redemptions.exists?(benefit_key: benefit.key)
    raise ArgumentError, "信用ポイントが不足しています（必要: #{benefit.cost_points}pt / 所持: #{credit_point}pt）" if credit_point < benefit.cost_points

    ActiveRecord::Base.transaction do
      decrement!(:credit_point,   benefit.cost_points)
      increment!(:max_loan_bonus, benefit.max_loan_bonus)
      credit_benefit_redemptions.create!(benefit_key: benefit.key, points_spent: benefit.cost_points)
    end
  end

end
