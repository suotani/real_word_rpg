require 'rails_helper'

RSpec.describe 'Store::Adventurers', type: :request do
  let(:user) { create(:user) }

  before { sign_in user }

  describe 'GET /store/adventurers' do
    it '冒険者がいなければ新規作成画面にリダイレクトする' do
      get store_adventurers_path
      expect(response).to redirect_to(new_store_adventurer_path)
    end

    it '冒険者がいればその詳細画面にリダイレクトする' do
      adventurer = create(:adventurer, user:)
      get store_adventurers_path
      expect(response).to redirect_to(store_adventurer_path(adventurer))
    end
  end

  describe 'GET /store/adventurers/new' do
    it '既に冒険者がいる場合は詳細画面にリダイレクトする' do
      adventurer = create(:adventurer, user:)
      get new_store_adventurer_path
      expect(response).to redirect_to(store_adventurer_path(adventurer))
    end
  end

  describe 'POST /store/adventurers' do
    it '既に冒険者がいる場合は作成されず詳細画面にリダイレクトする' do
      adventurer = create(:adventurer, user:)
      expect do
        post store_adventurers_path, params: { adventurer: { name: '二人目' } }
      end.not_to change(Adventurer, :count)
      expect(response).to redirect_to(store_adventurer_path(adventurer))
    end

    it '冒険者がいなければ作成できる' do
      expect do
        post store_adventurers_path, params: { adventurer: { name: 'はじめての冒険者' } }
      end.to change(Adventurer, :count).by(1)
      expect(response).to redirect_to(store_adventurer_path(Adventurer.last))
    end
  end
end
