namespace :adventurer_stage_clears do
  desc <<~DESC.squish
    フェーズ解禁(AdventurerStageClear)を導入する前に、既にステージへ成功していた
    冒険者を救済する一回限りのバックフィル。MaterialInventoryの行は
    MaterialInventory.add!でしか作られず、呼び出し元はAdventureChallengeServiceの
    ステージ成功時のみのため、「ある素材のMaterialInventory行が存在する」=
    「そのmaterial_keyを落とすステージに一度は成功したことがある」と正確に同値になる
    (数量を使い切って0になっていても行自体は残るので問題ない)。これを使って
    AdventurerStageClearを後付けで作成する。DRY_RUN=1で対象件数・内容のみ確認できる。
  DESC
  task backfill_from_material_inventories: :environment do
    dry_run = ActiveModel::Type::Boolean.new.cast(ENV['DRY_RUN'])

    created = 0
    skipped_no_adventurer = 0
    skipped_unknown_material = 0
    skipped_already_cleared = 0

    MaterialInventory.find_each do |inventory|
      stage = StageMaster.find_by(material_key: inventory.material_key)
      unless stage
        skipped_unknown_material += 1
        next
      end

      adventurer = Adventurer.find_by(user_id: inventory.user_id)
      unless adventurer
        skipped_no_adventurer += 1
        next
      end

      if AdventurerStageClear.exists?(adventurer_id: adventurer.id, stage_key: stage.key)
        skipped_already_cleared += 1
        next
      end

      puts "  adventurer_id=#{adventurer.id} #{adventurer.name}: #{stage.name}(#{stage.key})をクリア済みとして記録"

      AdventurerStageClear.create!(adventurer:, stage_key: stage.key) unless dry_run
      created += 1
    end

    puts "素材のmaterial_keyに対応するステージが見つからずスキップ: #{skipped_unknown_material}件" if skipped_unknown_material.positive?
    puts "冒険者が存在しないユーザーの素材のためスキップ: #{skipped_no_adventurer}件" if skipped_no_adventurer.positive?
    puts "既にクリア済みとして記録済みのためスキップ: #{skipped_already_cleared}件" if skipped_already_cleared.positive?
    puts(dry_run ? "(DRY_RUN のため作成は行っていません。#{created}件が移行対象です)" : "#{created}件を記録しました。")
  end
end
