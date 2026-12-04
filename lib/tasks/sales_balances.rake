namespace :sales_balances do
  desc <<~DESC.squish
    銀行返済が売上金(sales_balance)からのみ可能になる前の、既存SalesLogの蓄積を
    sales_balanceに反映する一回限りのバックフィル。各ユーザーのSalesLog.profit_amount
    合計を、現在のbalanceを上限にクランプしてsales_balanceへ加算・balanceから減算する
    (balanceが0未満にならないようにする)。sales_balanceが既に0でないユーザーは
    二重実行防止のためスキップする。DRY_RUN=1で対象件数・内容のみ確認できる。
  DESC
  task backfill_from_sales_logs: :environment do
    dry_run = ActiveModel::Type::Boolean.new.cast(ENV['DRY_RUN'])

    profit_by_user = Hash.new(0)
    SalesLog.find_each do |log|
      profit_by_user[log.user_id] += log.profit_amount
    end

    if profit_by_user.empty?
      puts '対象のSalesLogがありません。'
      next
    end

    updated = 0
    skipped_already_migrated = 0
    skipped_zero_profit = 0
    User.where(id: profit_by_user.keys, sales_balance: 0).find_each do |user|
      profit_total = profit_by_user[user.id]
      if profit_total <= 0
        skipped_zero_profit += 1
        next
      end

      amount = [profit_total, user.balance].min
      note = amount < profit_total ? "(balance不足のため#{profit_total}円中#{amount}円のみ移行)" : ''
      puts "  id=#{user.id} #{user.name}: balance #{user.balance} -> #{user.balance - amount}, " \
           "sales_balance 0 -> #{amount} #{note}"

      unless dry_run
        user.update!(balance: user.balance - amount, sales_balance: amount)
      end
      updated += 1
    end

    already_migrated = profit_by_user.keys.size - updated - skipped_zero_profit
    skipped_already_migrated = already_migrated if already_migrated.positive?

    puts "既にsales_balanceが設定済みのためスキップ: #{skipped_already_migrated}件" if skipped_already_migrated.positive?
    puts "profit_amount合計が0以下のためスキップ: #{skipped_zero_profit}件" if skipped_zero_profit.positive?
    puts(dry_run ? "(DRY_RUN のため更新は行っていません。#{updated}件が移行対象です)" : "#{updated}件を移行しました。")
  end
end
