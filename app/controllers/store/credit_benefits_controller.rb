class Store::CreditBenefitsController < Store::ApplicationController
  def index
    @benefits = CreditBenefit.all
    @redeemed_keys = current_user.credit_benefit_redemptions.pluck(:benefit_key)
  end

  def redeem
    benefit = CreditBenefit.find_by(id: params[:id])
    current_user.redeem_credit_benefit!(benefit&.key)
    redirect_to store_credit_benefits_path, notice: "「#{benefit.name}」と交換しました。"
  rescue ArgumentError => e
    redirect_to store_credit_benefits_path, alert: e.message
  end
end
