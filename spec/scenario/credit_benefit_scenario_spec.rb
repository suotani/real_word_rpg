require 'rails_helper'

RSpec.describe 'Credit Benefit Scenario', type: :system do
  # NOTE: シナリオの流れ：
  # 1. 街・店舗を持つユーザーでログイン（売上金・信用ポイントは事前に付与）
  # 2. 銀行画面で売上金・信用ポイントの表示、返済額の上限が売上金に制限されることを確認
  # 3. 返済を実行し、信用ポイントが増え、売上金が減ることを確認
  # 4. 信用ポイント特典画面で「借入上限+50,000円」を交換し、借入上限が上がることを確認
  it 'ユーザーが売上金の範囲でのみ銀行に返済でき、信用ポイントで借入上限上昇特典を交換できる' do
    user = create(:user, balance: 100_000, loan_amount: 80_000, sales_balance: 20_000, credit_point: 1_000)

    sign_in user

    # 銀行画面：売上金・信用ポイントの表示、返済上限が売上金(20,000円)であること
    visit store_bank_path
    expect(page).to have_content('借入残高')
    expect(page).to have_content('20,000円')
    expect(page).to have_content('1,000pt')

    max_amount = find_field('返済額（円）')[:max]
    expect(max_amount).to eq('20000')

    fill_in '返済額（円）', with: '20000'
    click_button '返済する'
    expect(page).to have_content('20,000円を返済しました')
    expect(user.reload.loan_amount).to eq(60_000)
    expect(user.reload.sales_balance).to eq(0)
    expect(user.reload.credit_point).to eq(21_000)

    # 特典画面：借入上限上昇特典を交換
    visit store_credit_benefits_path
    expect(page).to have_content('21,000pt')
    expect(page).to have_content('借入上限+50,000円')

    click_button '交換する'
    expect(page).to have_content('と交換しました')
    expect(page).to have_content('交換済み')
    expect(user.reload.credit_point).to eq(20_000)
    expect(user.reload.max_loan_bonus).to eq(50_000)
    expect(user.reload.effective_max_loan).to eq(User::MAX_LOAN + 50_000)

    visit store_bank_path
    expect(page).to have_content('上限（残枠）: 290,000円')
  end
end
