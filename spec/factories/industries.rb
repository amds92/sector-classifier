FactoryBot.define do
  factory :industry do
    sequence(:name) { |n| "Industry #{n}" }
    code { SecureRandom.hex(4).upcase }
    description { 'Test industry' }
    category { 'General' }
    external_id { nil }
    search_terms { [] }

    # Prevent Industry#ensure_embedding from calling external generator
    embedding { [0.0] }
  end
end
