# 🔐 Admin Access Guide

Quick guide to access the admin area with authentication.

---

## 🚀 First Time Setup

### 1. Run Migrations & Seeds

```bash
# Create users table
rails db:migrate

# Create initial admin user
rails db:seed
```

You should see:
```
✅ Admin user created:
   Email: admin@yourcompany.com
   Password: YourSecurePassword123!
   API Token: abc123...
```

### 2. Start Server

```bash
rails s
```

---

## 🔑 Login to Admin

### Method 1: API Token (Recommended for API)

```bash
# Save your admin token from seed output
export ADMIN_TOKEN="your_api_token_from_seed"

# Access admin dashboard
curl -X GET http://localhost:3000/admin \
  -H "X-API-Key: $ADMIN_TOKEN"
```

### Method 2: Login First (Session-based)

```bash
# Step 1: Login
curl -X POST http://localhost:3000/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "admin@yourcompany.com",
    "password": "YourSecurePassword123!"
  }'

# Response includes API token
{
  "message": "Logged in successfully",
  "user": {
    "id": 1,
    "email": "admin@yourcompany.com",
    "name": "System Administrator",
    "role": "admin"
  },
  "api_token": "abc123..."
}

# Step 2: Use the API token for subsequent requests
export ADMIN_TOKEN="abc123..."
```

---

## 👥 Access User Management

### List All Users

```bash
curl -X GET http://localhost:3000/admin/users \
  -H "X-API-Key: $ADMIN_TOKEN"
```

Response:
```json
{
  "users": [
    {
      "id": 1,
      "email": "admin@yourcompany.com",
      "name": "System Administrator",
      "role": "admin",
      "active": true,
      "two_factor_enabled?": false,
      "created_at": "2024-01-01T00:00:00.000Z",
      "created_by": null
    }
  ]
}
```

### View User Details

```bash
curl -X GET http://localhost:3000/admin/users/1 \
  -H "X-API-Key: $ADMIN_TOKEN"
```

### Create New User (Admin Only)

```bash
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

Response:
```json
{
  "message": "User created successfully",
  "user": {
    "id": 2,
    "email": "manager@example.com",
    "name": "John Manager",
    "role": "manager",
    "active": true
  },
  "api_token": "new_user_token_here"
}
```

### Update User

```bash
curl -X PATCH http://localhost:3000/admin/users/2 \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $ADMIN_TOKEN" \
  -d '{
    "name": "Updated Name",
    "role": "viewer"
  }'
```

### Deactivate User

```bash
curl -X POST http://localhost:3000/admin/users/2/toggle_active \
  -H "X-API-Key: $ADMIN_TOKEN"
```

---

## 📊 Access Dashboard

```bash
curl -X GET http://localhost:3000/admin \
  -H "X-API-Key: $ADMIN_TOKEN"
```

Response:
```json
{
  "stats": {
    "users": {
      "total": 1,
      "admins": 1,
      "managers": 0,
      "viewers": 0,
      "active": 1,
      "with_2fa": 0
    },
    "projects": 1,
    "industries": 3000,
    "classification_requests": 150
  },
  "latest_requests": [...],
  "recent_users": [...]
}
```

---

## 🔒 Access Control

### Role Requirements

| Endpoint | Admin | Manager | Viewer |
|----------|-------|---------|--------|
| `GET /admin` | ✅ | ✅ | ✅ |
| `GET /admin/users` | ✅ | ✅ | ❌ |
| `POST /admin/users` | ✅ | ❌ | ❌ |
| `PATCH /admin/users/:id` | ✅ | Limited | Self only |
| `DELETE /admin/users/:id` | ✅ | ❌ | ❌ |

### Authentication Methods

Both methods work for all endpoints:

1. **X-API-Key header** (recommended)
   ```bash
   -H "X-API-Key: your_token"
   ```

2. **Query parameter** (alternative)
   ```bash
   ?api_key=your_token
   ```

---

## ⚠️ Troubleshooting

### "Access denied. Admin privileges required"

You're logged in but not as admin. Check your role:

```bash
curl -X GET http://localhost:3000/admin/users/1 \
  -H "X-API-Key: $YOUR_TOKEN"
```

Only admins can access most admin endpoints.

### "API token is required"

You forgot to include the authentication header:

```bash
# Missing:
curl -X GET http://localhost:3000/admin/users

# Correct:
curl -X GET http://localhost:3000/admin/users \
  -H "X-API-Key: $ADMIN_TOKEN"
```

### "Invalid API token"

- Token may have expired (1 year validity)
- User may be deactivated
- Token was regenerated

Solution: Login again to get new token.

### Can't access after seed

Check if migration ran:

```bash
rails db:migrate:status

# If users table missing:
rails db:migrate
rails db:seed
```

---

## 🎯 Quick Reference

```bash
# Login
curl -X POST http://localhost:3000/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@yourcompany.com","password":"YourSecurePassword123!"}'

# Get API token from response, then:
export TOKEN="your_token_here"

# Dashboard
curl -H "X-API-Key: $TOKEN" http://localhost:3000/admin

# List users
curl -H "X-API-Key: $TOKEN" http://localhost:3000/admin/users

# Create user
curl -X POST http://localhost:3000/admin/users \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $TOKEN" \
  -d '{"email":"user@example.com","name":"User Name","password":"Pass123!","password_confirmation":"Pass123!","role":"viewer"}'

# View user
curl -H "X-API-Key: $TOKEN" http://localhost:3000/admin/users/1

# Update user
curl -X PATCH http://localhost:3000/admin/users/2 \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $TOKEN" \
  -d '{"role":"manager"}'

# Deactivate
curl -X POST http://localhost:3000/admin/users/2/toggle_active \
  -H "X-API-Key: $TOKEN"

# Logout
curl -X DELETE http://localhost:3000/auth/logout \
  -H "X-API-Key: $TOKEN"
```

---

**Pro Tip:** Save your API token in an environment variable to avoid typing it every time!

```bash
# Add to your ~/.zshrc or ~/.bashrc
export SECTOR_ADMIN_TOKEN="your_token_here"

# Then use:
curl -H "X-API-Key: $SECTOR_ADMIN_TOKEN" http://localhost:3000/admin/users
```

---

For complete authentication documentation, see [AUTHENTICATION.md](AUTHENTICATION.md)
