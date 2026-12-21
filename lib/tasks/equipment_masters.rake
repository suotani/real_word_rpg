namespace :equipment_masters do
  desc '冒険者装備マスタの初期データを投入する（既存の同名キーは属性を上書き更新）'
  task seed: :environment do
    EquipmentMaster.seed_defaults!
    puts "#{EquipmentMaster.count}件の装備マスタが登録されています。"
  end
end
