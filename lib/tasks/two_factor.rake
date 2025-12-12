# frozen_string_literal: true

namespace :two_factor do
  desc "Send 2FA recovery QR code to user's email"
  task :send_recovery, [:email] => :environment do |t, args|
    if args[:email].blank?
      puts "❌ Usage: rails two_factor:send_recovery[user@example.com]"
      exit 1
    end
    
    user = User.find_by(email: args[:email])
    
    if user.nil?
      puts "❌ User not found: #{args[:email]}"
      exit 1
    end
    
    unless user.otp_required_for_login?
      puts "❌ User #{user.email} doesn't have 2FA enabled"
      exit 1
    end
    
    puts "📧 Sending 2FA recovery QR code to #{user.email}..."
    
    if user.send_2fa_recovery_email
      puts "✅ QR code sent successfully!"
      puts "   Check #{user.email} for the recovery email"
      puts "   The email contains:"
      puts "   - QR code to scan"
      puts "   - Manual entry code"
      puts "   - Setup instructions"
    else
      puts "❌ Failed to send recovery email"
      puts "   Check logs for details"
      exit 1
    end
  end
  
  desc "List all users with 2FA enabled"
  task :list_enabled => :environment do
    users = User.where(otp_required_for_login: true).order(:email)
    
    if users.empty?
      puts "ℹ️  No users have 2FA enabled"
    else
      puts "\n👥 Users with 2FA enabled:\n"
      puts "─" * 60
      users.each do |user|
        status = user.otp_mandatory? ? "🔒 MANDATORY" : "✓ Enabled"
        puts "#{status.ljust(15)} │ #{user.email.ljust(30)} │ #{user.name}"
      end
      puts "─" * 60
      puts "\n📊 Total: #{users.count} user(s)"
    end
  end
end
