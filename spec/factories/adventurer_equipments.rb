FactoryBot.define do
  factory :adventurer_equipment do
    association :adventurer
    equipment_key { 'wooden_sword' }
    slot { 'weapon' }
    equipped { false }
  end
end
