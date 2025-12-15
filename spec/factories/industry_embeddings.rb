FactoryBot.define do
  factory :industry_embedding do
    industry
    term { 'test term' }
    industry_name { 'Test Industry' }
    category { 'General' }
    embedding { Array.new(1024, 0.0) }
  end
end
