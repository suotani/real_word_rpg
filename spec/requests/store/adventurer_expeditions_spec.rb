require 'rails_helper'

RSpec.describe 'Store::AdventurerExpeditions', type: :request do
  let(:user) { create(:user) }
  let(:adventurer) { create(:adventurer, user:) }

  before { sign_in user }

  describe 'GET /store/adventurers/:adventurer_id/expeditions' do
    it '探索履歴が無ければその旨を表示する' do
      get store_adventurer_adventurer_expeditions_path(adventurer)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('まだ探索していません')
    end

    it '結果判明前(pending)は成否・報酬を明かさない' do
      adventurer.adventurer_expeditions.create!(
        stage_key: 'shallow_cave', success: true, reward_money: 250, material_key: 'deep_scale', material_count: 2,
        dispatched_at: Time.current, resolves_at: 10.minutes.from_now
      )

      get store_adventurer_adventurer_expeditions_path(adventurer)

      expect(response.body).to include('結果判明まで')
      expect(response.body).not_to include('250')
    end

    it '結果判明後(resolves_at超過)は成否・報酬を表示する' do
      adventurer.adventurer_expeditions.create!(
        stage_key: 'shallow_cave', success: true, reward_money: 250, material_key: 'deep_scale', material_count: 2,
        dispatched_at: 11.minutes.ago, resolves_at: 1.minute.ago
      )

      get store_adventurer_adventurer_expeditions_path(adventurer)

      expect(response.body).to include('成功')
      expect(response.body).to include('250')
      expect(response.body).to include('鋭い牙')
    end

    it '失敗した探索は報酬なしと表示する' do
      adventurer.adventurer_expeditions.create!(
        stage_key: 'shallow_cave', success: false, reward_money: 0,
        dispatched_at: 11.minutes.ago, resolves_at: 1.minute.ago
      )

      get store_adventurer_adventurer_expeditions_path(adventurer)

      expect(response.body).to include('失敗')
    end

    it '他人の冒険者idを指定すると404になる' do
      other_adventurer = create(:adventurer)
      get store_adventurer_adventurer_expeditions_path(other_adventurer)
      expect(response).to have_http_status(:not_found)
    end
  end
end
