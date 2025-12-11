#!/bin/bash

echo "🔐 Generating .env file with secrets..."
echo ""

cd "$(dirname "$0")"

# Check if .env already exists
if [ -f .env ]; then
  echo "⚠️  .env file already exists!"
  read -p "Do you want to overwrite it? (y/N) " -n 1 -r
  echo
  if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "❌ Aborted. Existing .env file kept."
    exit 1
  fi
  echo ""
fi

echo "Generating secrets (this may take a moment)..."
DEVISE_SECRET=$(rails runner 'puts SecureRandom.hex(64)' 2>/dev/null)
OTP_SECRET=$(rails runner 'puts SecureRandom.hex(32)' 2>/dev/null)
AR_PRIMARY_KEY=$(openssl rand -base64 32)
AR_DETERMINISTIC_KEY=$(openssl rand -base64 32)
AR_KEY_SALT=$(openssl rand -base64 32)

if [ -z "$DEVISE_SECRET" ] || [ -z "$OTP_SECRET" ]; then
  echo "❌ Error: Could not generate secrets. Is Rails working?"
  exit 1
fi

# Copy from .env.example and replace secrets
cp .env.example .env

# Replace the placeholder values
sed -i.bak "s/your_devise_secret_key_here/$DEVISE_SECRET/" .env
sed -i.bak "s/your_otp_encryption_key_here/$OTP_SECRET/" .env
sed -i.bak "s/your_primary_key_here/$AR_PRIMARY_KEY/" .env
sed -i.bak "s/your_deterministic_key_here/$AR_DETERMINISTIC_KEY/" .env
sed -i.bak "s/your_key_derivation_salt_here/$AR_KEY_SALT/" .env

# Remove backup file
rm -f .env.bak

echo "✅ .env file created successfully!"
echo ""
echo "📋 Generated credentials:"
echo "   ADMIN_EMAIL: admin@yourcompany.com"
echo "   ADMIN_PASSWORD: YourSecurePassword123!"
echo ""
echo "⚠️  IMPORTANT: Change the password after first login!"
echo ""
echo "Next steps:"
echo "  1. Review .env file and update as needed"
echo "  2. Run: rails db:migrate"
echo "  3. Run: rails db:seed"
echo "  4. Run: rails s"
echo ""
