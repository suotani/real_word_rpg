FactoryBot.define do
  factory :adventurer do
    sequence(:name) { |n| "冒険者#{n}" }
    association :user
  end
end
