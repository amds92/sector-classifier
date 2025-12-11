puts "Seeding industries..."
industry_names = [
  { name: "Construction", code: "CONST" },
  { name: "Healthcare", code: "HEALTH" },
  { name: "Information Technology", code: "IT" },
  { name: "Hospitality", code: "HOSP" },
  { name: "Real Estate", code: "REALE" }
]

industry_records = industry_names.map do |attrs|
  Industry.find_or_create_by!(name: attrs[:name]) do |industry|
    industry.code = attrs[:code]
  end
end

puts "Seeding project..."
project = Project.find_or_create_by!(name: "Leadhub") do |p|
  p.status = "active"
  p.api_rate_limit = 120
end

industry_records.each do |industry|
  ProjectIndustry.find_or_create_by!(project:, industry:)
end

puts "Seeding API key..."
ApiKey.find_or_create_by!(project: project) do |key|
  key.status = "active"
  key.note = "Default Leadhub key"
end

puts "Seeding users..."
load Rails.root.join('db', 'seeds', 'users.rb')

puts "Seed complete."
