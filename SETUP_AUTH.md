# 🚀 Quick Setup Guide - Authentication System

Fast setup guide for the authentication system.

## Prerequisites

- Ruby 3.2.2
- PostgreSQL
- Rails 7.1+

## Step-by-Step Setup

### 1. Install Dependencies

```bash
bundle install
```

### 2. Configure Environment Variables

**Option A: Automatic (Recommended)**

```bash
# Run the script to auto-generate .env with secrets
chmod +x generate_env.sh
./generate_env.sh
```

This will:
- Copy `.env.example` to `.env`
- Generate secure random secrets
- Replace placeholder values

**Option B: Manual**

Copy `.env.example` to `.env`:

```bash
cp .env.example .env
```

Generate secrets:

```bash
# Generate Devise secret
rails runner 'puts SecureRandom.hex(64)'

# Generate OTP secret
rails runner 'puts SecureRandom.hex(32)'
```

Then edit `.env` and replace:
- `your_devise_secret_key_here` with first output
- `your_otp_encryption_key_here` with second output

### 3. Run Migrations

```bash
rails db:migrate
```

### 4. Create Initial Admin User

```bash
rails db:seed
```

You should see:

```
✅ Admin user created:
   Email: admin@yourcompany.com
   Password: YourSecurePassword123!
   API Token: abc123...
   
⚠️  IMPORTANT: Change the password after first login!
```

### 5. Test Authentication

```bash
# Start server
rails s

# In another terminal, test login
curl -X POST http://localhost:3000/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "admin@yourcompany.com",
    "password": "YourSecurePassword123!"
  }'
```

Expected response:

```json
{
  "message": "Logged in successfully",
  "user": {
    "id": 1,
    "email": "admin@yourcompany.com",
    "name": "System Administrator",
    "role": "admin"
  },
  "api_token": "your_token_here"
}
```

## Quick Commands

### Create New User (Admin Only)

```bash
# Save your admin token
export ADMIN_TOKEN="your_admin_token_here"

# Create a manager
curl -X POST http://localhost:3000/admin/users \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $ADMIN_TOKEN" \
  -d '{
    "email": "manager@example.com",
    "name": "John Manager",
    "password": "Manager123!",
    "password_confirmation": "Manager123!",
    "role": "manager",
    "active": true
  }'
```

### List All Users

```bash
curl -X GET http://localhost:3000/admin/users \
  -H "X-API-Key: $ADMIN_TOKEN"
```

### Enable Two-Factor Authentication

```bash
# 1. Get QR code (login first and use your token)
curl -X GET http://localhost:3000/auth/two_factor/setup \
  -H "X-API-Key: your_token"

# 2. Scan QR code with Google Authenticator

# 3. Enable 2FA with code from app
curl -X POST http://localhost:3000/auth/two_factor/enable \
  -H "Content-Type: application/json" \
  -H "X-API-Key: your_token" \
  -d '{
    "otp_attempt": "123456"
  }'
```

## Password Requirements

- ✅ Minimum 8 characters
- ✅ At least one uppercase letter (A-Z)
- ✅ At least one lowercase letter (a-z)
- ✅ At least one digit (0-9)

## User Roles

| Role | Permissions |
|------|-------------|
| **Admin** | Full access - create users, manage system |
| **Manager** | Operational access - manage leads, classifications |
| **Viewer** | Read-only access - view reports, analytics |

## Troubleshooting

### "OTP_SECRET_ENCRYPTION_KEY not set"

Add to `.env`:

```env
OTP_SECRET_ENCRYPTION_KEY=$(rails runner 'puts SecureRandom.hex(32)')
```

### "Devise secret key not set"

Add to `.env`:

```env
DEVISE_SECRET_KEY=$(rails runner 'puts SecureRandom.hex(64)')
```

### "User already exists"

Skip seed or delete existing users:

```bash
rails console
User.destroy_all
exit

rails db:seed
```

## Next Steps

1. ✅ Login with admin credentials
2. ✅ Change default password
3. ✅ Enable 2FA for admin account
4. ✅ Create team users
5. ✅ Test API authentication

## Full Documentation

For complete documentation, see [AUTHENTICATION.md](AUTHENTICATION.md)

---

**Need help?** Check the full authentication documentation or open an issue.
