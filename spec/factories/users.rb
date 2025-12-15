FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { 'Password123!' }
    password_confirmation { 'Password123!' }
    name { 'Test User' }
    role { 'viewer' }
    active { true }
    confirmed_at { Time.current }

    trait :admin do
      role { 'admin' }
    end

    trait :manager do
      role { 'manager' }
    end

    trait :with_2fa do
      encrypted_otp_secret { SecureRandom.hex(10) }
      otp_required_for_login { true }
    end
  end
end
