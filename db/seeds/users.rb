# frozen_string_literal: true

# Create initial admin user if none exists
if User.admins.empty?
  admin = User.new(
    email: ENV.fetch('ADMIN_EMAIL', 'admin@sector-classifier.com'),
    password: ENV.fetch('ADMIN_PASSWORD', 'Admin123!'),
    password_confirmation: ENV.fetch('ADMIN_PASSWORD', 'Admin123!'),
    name: 'System Administrator',
    role: 'admin',
    active: true
  )
  
  # Skip email confirmation for initial admin
  admin.skip_confirmation!
  admin.save!

  puts "✅ Admin user created:"
  puts "   Email: #{admin.email}"
  puts "   Password: #{ENV.fetch('ADMIN_PASSWORD', 'Admin123!')}"
  puts "   API Token: #{admin.api_token}"
  puts "   Status: Email confirmed (auto-confirmed)"
  puts ""
  puts "⚠️  IMPORTANT: Change the password after first login!"
  puts ""
else
  puts "ℹ️  Admin user already exists. Skipping creation."
end

# Create sample users for testing (only in development)
if Rails.env.development? && User.count < 5
  admin = User.admins.first

  # Create a manager
  manager = User.find_or_initialize_by(email: 'manager@example.com') do |u|
    u.password = 'Manager123!'
    u.password_confirmation = 'Manager123!'
    u.name = 'Sample Manager'
    u.role = 'manager'
    u.active = true
    u.created_by = admin
  end
  manager.skip_confirmation! if manager.new_record?
  manager.save!

  # Create a viewer
  viewer = User.find_or_initialize_by(email: 'viewer@example.com') do |u|
    u.password = 'Viewer123!'
    u.password_confirmation = 'Viewer123!'
    u.name = 'Sample Viewer'
    u.role = 'viewer'
    u.active = true
    u.created_by = admin
  end
  viewer.skip_confirmation! if viewer.new_record?
  viewer.save!

  puts "✅ Sample users created (development only):"
  puts "   Manager: manager@example.com / Manager123!"
  puts "   Viewer: viewer@example.com / Viewer123!"
  puts ""
end
