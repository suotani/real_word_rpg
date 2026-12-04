namespace :profit_balances do
  desc <<~DESC.squish
    銀行返済が利益(profit_balance)からのみ可能になる前の、既存SalesLogの蓄積を
    profit_balanceに反映する一回限りのバックフィル。各ユーザーのSalesLog.profit_amount
    合計をprofit_balanceに設定する(売上発生時にbalanceとprofit_balanceを並行して
    積む仕様と揃えるため、balanceは変更しない)。profit_balanceが既に0でない
    ユーザーは二重実行防止のためスキップする。DRY_RUN=1で対象件数・内容のみ確認できる。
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
    skipped_zero_profit = 0
    User.where(id: profit_by_user.keys, profit_balance: 0).find_each do |user|
      profit_total = profit_by_user[user.id]
      if profit_total <= 0
        skipped_zero_profit += 1
        next
      end

      puts "  id=#{user.id} #{user.name}: profit_balance 0 -> #{profit_total}"

      user.update!(profit_balance: profit_total) unless dry_run
      updated += 1
    end

    already_migrated = profit_by_user.keys.size - updated - skipped_zero_profit
    puts "既にprofit_balanceが設定済みのためスキップ: #{already_migrated}件" if already_migrated.positive?
    puts "profit_amount合計が0以下のためスキップ: #{skipped_zero_profit}件" if skipped_zero_profit.positive?
    puts(dry_run ? "(DRY_RUN のため更新は行っていません。#{updated}件が移行対象です)" : "#{updated}件を移行しました。")
  end
end
