FactoryBot.define do
  factory :adventure_log do
    association :adventurer
    stage_key { 'shallow_cave' }
    success { true }
    reward_money { 100 }
  end
end
