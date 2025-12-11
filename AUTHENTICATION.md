# 🔐 Authentication & Authorization System

Complete guide for the Sector Classifier authentication system with Devise, Two-Factor Authentication (2FA), and role-based permissions.

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [User Roles & Permissions](#user-roles--permissions)
3. [Setup & Installation](#setup--installation)
4. [API Authentication](#api-authentication)
5. [Two-Factor Authentication (2FA)](#two-factor-authentication-2fa)
6. [API Endpoints](#api-endpoints)
7. [Usage Examples](#usage-examples)
8. [Security Best Practices](#security-best-practices)

---

## Overview

The system implements a comprehensive authentication and authorization framework:

- **Devise** for user authentication
- **Two-Factor Authentication (TOTP)** for enhanced security
- **Pundit** for role-based authorization
- **API Token** authentication for programmatic access
- **Admin-only** user creation

---

## User Roles & Permissions

### 🔴 Admin
**Full system access**

- ✅ Create, update, delete users
- ✅ Manage all projects and industries
- ✅ Access all API endpoints
- ✅ View all analytics and reports
- ✅ Change user roles
- ✅ Activate/deactivate users

### 🟡 Manager
**Operational management**

- ✅ View all users (except admins)
- ✅ Manage leads and classifications
- ✅ Access API for classification
- ✅ View analytics and reports
- ❌ Cannot create/delete users
- ❌ Cannot change roles

### 🟢 Viewer
**Read-only access**

- ✅ View own profile
- ✅ Access analytics and reports
- ✅ Use classification API with token
- ❌ Cannot manage users
- ❌ Cannot modify system settings
- ❌ Cannot create leads

---

## Setup & Installation

### 1. Install Dependencies

```bash
# Add to Gemfile (already done)
bundle install
```

### 2. Run Migrations

```bash
# Create users table
rails db:migrate
```

### 3. Configure Environment Variables

Create/update `.env` file:

```env
# Devise secret (generate with: rails secret)
DEVISE_SECRET_KEY=your_secret_key_here

# OTP encryption key (generate with: SecureRandom.hex(32))
OTP_SECRET_ENCRYPTION_KEY=your_otp_encryption_key_here

# Initial admin credentials
ADMIN_EMAIL=admin@yourcompany.com
ADMIN_PASSWORD=YourSecurePassword123!

# Mailer configuration
MAILER_FROM=noreply@yourcompany.com
```

### 4. Create Initial Admin User

```bash
# Run seeds
rails db:seed

# Or create manually in Rails console
rails console

User.create!(
  email: 'admin@example.com',
  password: 'SecurePassword123!',
  password_confirmation: 'SecurePassword123!',
  name: 'Admin User',
  role: 'admin',
  active: true
)
```

---

## API Authentication

The system supports **two authentication methods**:

### Method 1: Session-Based (Login)

```bash
# Login
curl -X POST http://localhost:3000/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "admin@example.com",
    "password": "SecurePassword123!"
  }'

# Response
{
  "message": "Logged in successfully",
  "user": {
    "id": 1,
    "email": "admin@example.com",
    "name": "Admin User",
    "role": "admin"
  },
  "api_token": "abc123..."
}
```

### Method 2: API Token (Recommended for API)

```bash
# Use API token in header
curl -X POST http://localhost:3000/api/v1/semantic_search \
  -H "Content-Type: application/json" \
  -H "X-API-Key: your_api_token_here" \
  -d '{"items": [...]}'
```

**API Token Features:**
- ✅ No session required
- ✅ Long-lived (1 year validity)
- ✅ Can be regenerated
- ✅ Ideal for service-to-service communication

---

## Two-Factor Authentication (2FA)

### Enable 2FA

**Step 1: Setup (Get QR Code)**

```bash
GET /auth/two_factor/setup
Authorization: Bearer <session_or_token>

# Response
{
  "secret": "BASE32ENCODEDSECRET",
  "qr_code": "<svg>...</svg>",
  "backup_codes": ["abc123", "def456", ...],
  "enabled": false,
  "provisioning_uri": "otpauth://totp/..."
}
```

**Step 2: Scan QR Code**
- Use Google Authenticator, Authy, or similar app
- Scan the QR code from the response

**Step 3: Enable 2FA**

```bash
POST /auth/two_factor/enable
Content-Type: application/json

{
  "otp_attempt": "123456"
}

# Response
{
  "message": "Two-factor authentication enabled successfully",
  "backup_codes": ["abc123", "def456", ...]
}
```

⚠️ **IMPORTANT:** Save backup codes in a secure location!

### Login with 2FA

```bash
# Step 1: Initial login
POST /auth/login
{
  "email": "user@example.com",
  "password": "password"
}

# Response
{
  "requires_two_factor": true,
  "message": "Please provide your two-factor authentication code"
}

# Step 2: Verify OTP
POST /auth/verify_otp
{
  "email": "user@example.com",
  "password": "password",
  "otp_attempt": "123456"
}

# Response
{
  "message": "Logged in successfully",
  "user": {...},
  "api_token": "..."
}
```

### Disable 2FA

```bash
POST /auth/two_factor/disable
Content-Type: application/json

{
  "otp_attempt": "123456"
}

# Or with backup code
{
  "backup_code": "abc123"
}
```

### Regenerate Backup Codes

```bash
POST /auth/two_factor/regenerate_backup_codes
Content-Type: application/json

{
  "otp_attempt": "123456"
}

# Response
{
  "message": "Backup codes regenerated successfully",
  "backup_codes": ["new123", "new456", ...]
}
```

---

## API Endpoints

### Authentication Endpoints

| Method | Endpoint | Description | Auth Required |
|--------|----------|-------------|---------------|
| POST | `/auth/login` | Login | No |
| DELETE | `/auth/logout` | Logout | Yes |
| POST | `/auth/verify_otp` | Verify 2FA code | No |
| GET | `/auth/two_factor/setup` | Get 2FA setup info | Yes |
| POST | `/auth/two_factor/enable` | Enable 2FA | Yes |
| POST | `/auth/two_factor/disable` | Disable 2FA | Yes |
| POST | `/auth/two_factor/regenerate_backup_codes` | Regenerate backup codes | Yes |

### User Management Endpoints (Admin Only)

| Method | Endpoint | Description | Role Required |
|--------|----------|-------------|---------------|
| GET | `/admin/users` | List users | Admin, Manager |
| GET | `/admin/users/:id` | Get user details | Admin, Manager, Self |
| POST | `/admin/users` | Create user | Admin |
| PATCH | `/admin/users/:id` | Update user | Admin, Manager (limited), Self (limited) |
| DELETE | `/admin/users/:id` | Deactivate user | Admin |
| POST | `/admin/users/:id/toggle_active` | Activate/deactivate | Admin |
| POST | `/admin/users/:id/regenerate_api_token` | Regenerate API token | Admin, Self |

---

## Usage Examples

### Create New User (Admin Only)

```bash
curl -X POST http://localhost:3000/admin/users \
  -H "Content-Type: application/json" \
  -H "X-API-Key: admin_api_token" \
  -d '{
    "email": "newuser@example.com",
    "name": "New User",
    "password": "SecurePass123!",
    "password_confirmation": "SecurePass123!",
    "role": "manager",
    "active": true
  }'

# Response
{
  "message": "User created successfully",
  "user": {
    "id": 2,
    "email": "newuser@example.com",
    "name": "New User",
    "role": "manager",
    "active": true
  },
  "api_token": "new_user_token_here"
}
```

### List All Users

```bash
curl -X GET http://localhost:3000/admin/users \
  -H "X-API-Key: admin_or_manager_token"

# Response
{
  "users": [
    {
      "id": 1,
      "email": "admin@example.com",
      "name": "Admin User",
      "role": "admin",
      "active": true,
      "two_factor_enabled?": true,
      "created_at": "2024-01-01T00:00:00.000Z",
      "created_by": {
        "id": null,
        "name": null,
        "email": null
      }
    },
    ...
  ]
}
```

### Update User

```bash
# Admin updating any user
curl -X PATCH http://localhost:3000/admin/users/2 \
  -H "Content-Type: application/json" \
  -H "X-API-Key: admin_token" \
  -d '{
    "name": "Updated Name",
    "role": "viewer"
  }'

# User updating own profile
curl -X PATCH http://localhost:3000/admin/users/2 \
  -H "Content-Type: application/json" \
  -H "X-API-Key: user_own_token" \
  -d '{
    "name": "My New Name",
    "password": "NewPassword123!",
    "password_confirmation": "NewPassword123!"
  }'
```

### Deactivate User

```bash
curl -X POST http://localhost:3000/admin/users/2/toggle_active \
  -H "X-API-Key: admin_token"

# Response
{
  "message": "User deactivated",
  "user": {
    "id": 2,
    "active": false
  }
}
```

### Regenerate API Token

```bash
curl -X POST http://localhost:3000/admin/users/1/regenerate_api_token \
  -H "X-API-Key: current_api_token"

# Response
{
  "message": "API token regenerated successfully",
  "api_token": "new_token_here",
  "api_token_created_at": "2024-01-01T12:00:00.000Z"
}
```

---

## Security Best Practices

### Password Requirements

Passwords must meet the following criteria:
- ✅ Minimum 8 characters
- ✅ At least one uppercase letter
- ✅ At least one lowercase letter
- ✅ At least one digit

### Account Lockout

- 🔒 Account locks after **5 failed login attempts**
- 🔓 Automatic unlock after **1 hour**
- 📧 Unlock email sent to user

### Two-Factor Authentication

- ✅ **Recommended for all admin accounts**
- ✅ TOTP-based (compatible with Google Authenticator, Authy)
- ✅ 10 backup codes generated
- ✅ Backup codes can be regenerated

### API Token Management

- 🔑 Tokens are **32-byte random hex** (256-bit security)
- ⏰ Tokens expire after **1 year**
- 🔄 Tokens can be regenerated at any time
- 🚫 Deactivated users' tokens are immediately invalid

### Audit Trail

All user management actions are tracked:
- Created by (user who created)
- Updated by (user who last updated)
- Sign-in tracking (IP, timestamp, count)

---

## Testing

### Test Authentication Flow

```bash
# 1. Login
TOKEN=$(curl -s -X POST http://localhost:3000/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@example.com","password":"Admin123!"}' | \
  jq -r '.api_token')

# 2. Use token to access protected endpoint
curl -X GET http://localhost:3000/admin/users \
  -H "X-API-Key: $TOKEN"

# 3. Logout
curl -X DELETE http://localhost:3000/auth/logout \
  -H "X-API-Key: $TOKEN"
```

---

## Troubleshooting

### "Invalid API token"
- ✅ Check token hasn't expired (1 year validity)
- ✅ Verify user is active
- ✅ Confirm token wasn't regenerated

### "Account is locked"
- ✅ Wait 1 hour for automatic unlock
- ✅ Or contact admin to unlock manually

### "Two-factor code invalid"
- ✅ Verify time on device is synchronized
- ✅ Check if using correct account in authenticator app
- ✅ Try backup code if available

### "Not authorized"
- ✅ Check user role has required permissions
- ✅ Verify user account is active
- ✅ Confirm authentication is valid

---

## Next Steps

1. **Run migrations:** `rails db:migrate`
2. **Create admin:** `rails db:seed`
3. **Test login:** Use Postman or curl
4. **Enable 2FA:** For admin accounts
5. **Create team users:** Via admin interface

---

**Last Updated:** 2024-12-11  
**Version:** 1.0.0
