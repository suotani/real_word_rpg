require 'rails_helper'

RSpec.describe 'Adventurer Scenario', type: :system do
  # NOTE: シナリオの流れ：
  # 1. 冒険者を作成
  # 2. 武器・防具を購入して装備する
  # 3. ステージに挑戦する(成功するまでrandを固定して確実に成功させる)
  # 4. 入手した特別な素材でより強い装備をクラフトし、装備し直す
  it 'ユーザーが冒険者を作り、装備を購入・クラフトしてステージに挑戦できる' do
    user = create(:user, balance: 10_000, credit_point: 2_000)
    sign_in user

    # 冒険者を作成
    visit new_store_adventurer_path
    fill_in '名前', with: 'テスト冒険者'
    click_button '仲間にする'
    expect(page).to have_content('テスト冒険者を仲間にしました')

    adventurer = Adventurer.find_by!(name: 'テスト冒険者')

    # 武器・防具を購入
    visit store_adventurer_adventurer_equipments_path(adventurer)
    within find('.card-title', text: '購入できる装備', exact_text: true).ancestor('.card') do
      click_button '購入する', match: :first # 木の剣(300円)
    end
    expect(page).to have_content('購入しました')
    expect(user.reload.balance).to eq(9_700)

    # 購入した装備を装備する
    within find('.card-title', text: '所持している装備', exact_text: true).ancestor('.card') do
      click_button '装備する'
    end
    expect(page).to have_content('を装備しました')

    # ステージに挑戦(確実に成功させるため乱数を固定)
    allow_any_instance_of(AdventureChallengeService).to receive(:rand).with(no_args).and_return(0.0)
    allow_any_instance_of(AdventureChallengeService).to receive(:rand).with(100..300).and_return(200)
    allow_any_instance_of(AdventureChallengeService).to receive(:rand).with(1..2).and_return(2)

    visit store_adventurer_path(adventurer)
    within find('.card-title', text: 'ステージ', exact_text: true).ancestor('.card') do
      click_button '挑戦する', match: :first # 浅瀬の洞窟
    end
    expect(page).to have_content('に成功！')
    expect(user.reload.balance).to eq(9_900) # 9,700 + 200
    expect(MaterialInventory.find_by(user:, material_key: 'deep_scale').quantity).to eq(2)

    # 入手した素材でより強い装備をクラフト
    # 深海の大槍(deep_spear)の素材: deep_scale x5(もう3個追加) + 下位装備として水流の剣(aqua_sword)が必要
    MaterialInventory.add!(user, 'deep_scale', 3)
    visit store_adventurer_adventurer_equipments_path(adventurer)
    within find('.card-title', text: '購入できる装備', exact_text: true).ancestor('.card') do
      within find('tr', text: '水流の剣') do
        click_button '購入する'
      end
    end
    expect(page).to have_content('購入しました')
    expect(user.reload.balance).to eq(8_700) # 9,900 - 1,200(水流の剣)

    within find('.card-title', text: '特別な素材で作れる装備', exact_text: true).ancestor('.card') do
      click_button '作成する', match: :first # 深海の大槍(deep_scale x5 + 水流の剣)
    end
    expect(page).to have_content('作成しました')
    expect(MaterialInventory.find_by(user:, material_key: 'deep_scale').quantity).to eq(0)

    within find('.card-title', text: '所持している装備', exact_text: true).ancestor('.card') do
      expect(page).to have_content('深海の大槍')
      expect(page).not_to have_content('水流の剣') # 素材として消費され、所持装備から無くなっている
    end
  end
end
