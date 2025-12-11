# frozen_string_literal: true

Devise.setup do |config|
  # The secret key used by Devise. Devise uses this key to generate
  # random tokens. Changing this key will render invalid all existing
  # confirmation, reset password and unlock tokens in the database.
  config.secret_key = ENV.fetch('DEVISE_SECRET_KEY') { SecureRandom.hex(64) }

  # ==> Mailer Configuration
  # Configure the e-mail address which will be shown in Devise::Mailer,
  # note that it will be overwritten if you use your own mailer class
  # with default "from" parameter.
  config.mailer_sender = ENV.fetch('MAILER_FROM', 'noreply@sector-classifier.com')

  # Configure the class responsible to send e-mails.
  config.mailer = 'Devise::Mailer'
  
  # Confirmation token expiration (default: 3 days)
  config.confirm_within = 3.days
  
  # Reconfirmable: send email on email change
  config.reconfirmable = true

  # ==> ORM configuration
  require 'devise/orm/active_record'

  # ==> Configuration for any authentication mechanism
  # Configure which keys are used when authenticating a user.
  config.authentication_keys = [:email]

  # Configure parameters from the request object used for authentication.
  config.request_keys = []

  # If http headers should be returned for AJAX requests. True by default.
  config.http_authenticatable_on_xhr = true

  # The realm used in Http Basic Authentication. 'Application' by default.
  # config.http_authentication_realm = 'Application'

  # It will change confirmation, password recovery and other workflows
  # to behave the same regardless if the e-mail provided was right or wrong.
  # Does not affect registerable.
  config.paranoid = true

  # By default Devise will store the user in session.
  config.skip_session_storage = [:http_auth, :token_auth]

  # By default, Devise cleans up the CSRF token on authentication to
  # avoid CSRF token fixation attacks. This means that, when using AJAX
  # requests for sign in and sign up, you need to get a new CSRF token
  # from the server. You can disable this option at your own risk.
  # config.clean_up_csrf_token_on_authentication = true

  # ==> Configuration for :database_authenticatable
  # For bcrypt, this is the cost for hashing the password and defaults to 12.
  config.stretches = Rails.env.test? ? 1 : 12

  # ==> Configuration for :recoverable
  # Time interval you can reset your password with a reset password key.
  config.reset_password_within = 6.hours

  # ==> Configuration for :rememberable
  # The time the user will be remembered without asking for credentials again.
  config.remember_for = 2.weeks

  # ==> Configuration for :trackable
  # Defines which strategy will be used to track users' sign in timestamps and IP addresses.
  config.sign_in_after_reset_password = true

  # ==> Configuration for :lockable
  # Defines which strategy will be used to lock an account.
  config.lock_strategy = :failed_attempts

  # Defines which key will be used when locking and unlocking an account
  config.unlock_keys = [:email]

  # Defines which strategy will be used to unlock an account.
  config.unlock_strategy = :email

  # Number of authentication tries before locking an account
  config.maximum_attempts = 5

  # Time interval to unlock the account if :time is enabled as unlock_strategy.
  config.unlock_in = 1.hour

  # Warn on the last attempt before the account is locked.
  config.last_attempt_warning = true

  # ==> Configuration for :two_factor_authenticatable
  # Note: OTP length is configured in devise-two-factor gem, not here

  # ==> Navigation configuration
  # Lists the formats that should be treated as navigational.
  config.navigational_formats = ['*/*', :html, :turbo_stream]

  # The default HTTP method used to sign out a resource. Default is :delete.
  config.sign_out_via = :delete
end
