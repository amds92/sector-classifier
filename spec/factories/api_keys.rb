FactoryBot.define do
  factory :api_key do
    project
    token { SecureRandom.hex(20) }
    status { 'active' }
    note { 'Test key' }
  end
end
