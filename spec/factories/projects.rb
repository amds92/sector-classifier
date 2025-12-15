FactoryBot.define do
  factory :project do
    sequence(:name) { |n| "Project #{n}" }
    status { 'active' }
    api_rate_limit { 60 }
    webhook_enabled { false }
    webhook_url { nil }
    webhook_secret { SecureRandom.hex(32) }
    active_jobs_count { 0 }
    max_queue_size { 10 }

    trait :with_webhook do
      webhook_enabled { true }
      webhook_url { 'https://example.com/webhook' }
      webhook_secret { SecureRandom.hex(32) }
    end
  end
end
