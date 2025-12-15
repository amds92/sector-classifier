FactoryBot.define do
  factory :b2b_lead do
    company_name { 'ACME Inc.' }
    contact_name { 'John Doe' }
    sequence(:email) { |n| "lead#{n}@example.com" }
    phone { '+49 911 000 000' }
    message { 'Interested in the API' }
    industry { 'Technology' }
    company_size { '11-50' }
    status { 'new' }
    notes { nil }
    source { 'landing_page' }
  end
end
