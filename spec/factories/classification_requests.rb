FactoryBot.define do
  factory :classification_request do
    project
    api_key
    industry

    request_text { 'Test request' }
    status { 'ok' }
    score { 0.9 }
    meta_data { {} }
    job_status { 'sync' }

    trait :async_queued do
      job_status { 'queued' }
      job_id { SecureRandom.uuid }
    end

    trait :processing do
      job_status { 'processing' }
      job_id { SecureRandom.uuid }
      started_at { Time.current }
    end

    trait :completed do
      job_status { 'completed' }
      job_id { SecureRandom.uuid }
      started_at { 2.seconds.ago }
      completed_at { Time.current }
    end

    trait :failed do
      job_status { 'failed' }
      job_id { SecureRandom.uuid }
      started_at { 2.seconds.ago }
      completed_at { Time.current }
      status { 'error' }
      meta_data { { 'error' => 'Pipeline error' } }
    end

    trait :webhook_failed do
      completed
      webhook_error { 'Timeout' }
      webhook_response_code { nil }
      retry_count { 1 }
    end
  end
end
