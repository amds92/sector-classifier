source "https://rubygems.org"

ruby "3.2.2"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 7.1.5", ">= 7.1.5.2"

# Use PostgreSQL as the database for Active Record
gem "pg", ">= 1.5"

# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"

# Use Redis adapter to run Action Cable in production
gem "redis", ">= 4.0.1"

# Background job processing
gem "sidekiq", "~> 7.0"

# Use Kredis to get higher-level data types in Redis [https://github.com/rails/kredis]
# gem "kredis"

# Authentication & Authorization
gem "devise", "~> 4.9"
gem "devise-two-factor", "~> 5.0"
gem "rqrcode", "~> 2.0"  # QR code generation for 2FA setup
gem "pundit", "~> 2.3"   # Authorization policies

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# CORS
gem "rack-cors"
gem "elasticsearch-model"
gem "elasticsearch-transport"
gem "httparty"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ]
  gem "rspec-rails", "~> 6.1"
  gem "factory_bot_rails"
  gem "faker"
  
  # API documentation
  gem 'rswag-api'
  gem 'rswag-specs'
end

group :development do
  gem 'rswag-ui'
end

group :development do
  # Preview emails in browser instead of sending them
  gem "letter_opener", "~> 1.8"
  
  # Speed up commands on slow machines / big apps [https://github.com/rails/spring]
  # gem "spring"
end
