class Store::GuideController < Store::ApplicationController
  def index
    user = current_user
    max_loan_str = ActionController::Base.helpers.number_with_delimiter(User::MAX_LOAN)

    has_town             = user.town.present?
    has_borrowed         = user.loan_amount > 0
    has_store            = user.stores.exists?
    has_stock            = Stock.joins(:store).where(stores: { user_id: user.id }).exists?
    has_listed           = Stock.joins(:store).where(stores: { user_id: user.id }, listed: true).exists?
    has_recipe           = Recipe.joins(:store).where(stores: { user_id: user.id }).exists?
    has_sold             = user.sales_logs.exists?
    has_employee         = user.stores.where.not(employee_type_id: nil).exists?
    has_redeemed_benefit = user.credit_benefit_redemptions.exists?
    has_repaid           = user.credit_point > 0 || has_redeemed_benefit
    has_adventurer       = user.adventurers.exists?

    @steps = [
      { num: 1, title: 'まちをつくろう', done: has_town,
        body: 'はじめに、じぶんのまちをつくります。まちができると「ちゅうおうおろしうりいちば」がじどうでできあがります。そこにはいろんな商品がならんでいます。' },
      { num: 2, title: '銀行からお金をかりよう', done: has_borrowed,
        body: "さいしょはお金がありません。銀行から最大#{max_loan_str}円までかりることができます。すこしずつかりることもできます。" },
      { num: 3, title: 'お店をひらこう', done: has_store,
        body: 'かりたお金でお店をひらきましょう。お店のしゅるい（カテゴリ）によってひらくためのお金がちがいます。' },
      { num: 4, title: 'いちばで仕入れをしよう', done: has_stock,
        body: 'ちゅうおうおろしうりいちばで商品を仕入れます。仕入れたものがじぶんのお店の在庫になります。' },
      { num: 5, title: '商品を出品しよう', done: has_listed,
        body: '在庫の一覧から「出品する」をえらんで、うりたいねだんをきめます。仕入れたねだんに近いほど売れやすくなります。' },
      { num: 6, title: '仮想のお客さんが買ってくれる', done: has_sold,
        body: '毎時間、仮想のお客さんが来てお店の商品を買ってくれます。売れるとじぶんの残高がふえます。' },
      { num: 7, title: 'レシピでものをつくろう（クラフト）', done: has_recipe,
        body: 'ふくすうの在庫をざいりょうにして、あたらしい商品をつくることができます。これをクラフトといいます。' },
      { num: 8, title: '従業員をやとおう', done: has_employee,
        body: 'お店は従業員を1人までやとえます。やとうと、商品が目立ちやすくなったり、仕入れが安くなったり、来てくれるお客さんが増えたりします（お店ごとに常に1人まで、やとい直すと入れ替わります）。' },
      { num: 9, title: '銀行にかえそう', done: has_repaid,
        body: '商品が売れた利益から、かりたぶんをかえすことができます。すこしずつかえすこともできます。かえした金額とおなじだけ「しんようポイント」がたまります。' },
      { num: 10, title: 'しんようポイントで特典と交換しよう', done: has_redeemed_benefit,
        body: '銀行へのへんさいでたまった「しんようポイント」は、特典と交換できます。さいしょの特典は、かりられるお金の上限が50,000円ふえる「借入上限アップ」です。' },
      { num: 11, title: '冒険者をむかえて装備をきたえよう', done: has_adventurer,
        body: '「冒険者」をむかえ、装備を買ったりクラフトしたりしてステージに挑戦させましょう。せいこうすると報酬のお金とざいりょう（クラフトの素材）がもらえます（1日3回まで）。装備の購入・クラフトには残高だけでなく「しんようポイント」も必要です。' },
    ]
  end
end
