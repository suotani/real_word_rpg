require 'rails_helper'

RSpec.describe 'Htmladmin::ManagedHtmls#index', type: :request do
  let(:user) { create(:user) }

  before { sign_in user }

  it '一覧画面が正常に表示される(メモがない場合)' do
    get htmladmin_managed_htmls_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('新しいメモを作成')
  end

  it 'メモがある場合もカードとして表示される' do
    managed_html = user.managed_htmls.create!(title: 'テストメモ', level: 0, note: 'メモの中身')
    get htmladmin_managed_htmls_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('テストメモ')
    expect(response.body).to include(ManagedHtml::LEVEL[0])
  end
end
