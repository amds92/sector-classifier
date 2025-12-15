FactoryBot.define do
  factory :request_classification_log do
    project
    api_key
    request_text { 'Test request text' }
    raw_response_json { {} }
    status { 'ok' }
    response_payload { {} }
    validator_logs { [] }
    pipeline_steps { [] }
  end
end
