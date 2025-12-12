# frozen_string_literal: true

class TwoFactorMailer < ApplicationMailer
  def qr_code_email(user, qr_code_svg)
    @user = user
    @qr_code_svg = qr_code_svg
    @secret = user.otp_secret
    
    mail(
      to: @user.email,
      subject: 'Two-Factor Authentication - QR Code Recovery'
    )
  end
end
