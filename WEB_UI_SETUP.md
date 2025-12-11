# 🎨 Web UI Setup - Sistema Completo

Transformação de API-only para aplicação web completa com interface administrativa.

---

## ✅ O Que Já Foi Feito

### 1. Gems Adicionadas
- ✅ `tailwindcss-rails` - Styling
- ✅ `view_component` - Componentes reutilizáveis
- ✅ `letter_opener` - Preview de emails local

### 2. Configuração Base
- ✅ `ApplicationController` convertido de `ActionController::API` para `ActionController::Base`
- ✅ Email confirmation configurado (`confirmable`)
- ✅ Letter opener configurado para development
- ✅ Migration atualizada com campos de confirmation
- ✅ Rotas Devise web adicionadas

---

## 🚧 Próximos Passos (TO-DO)

### 1. Bundle Install
```bash
bundle install
```

### 2. Instalar Tailwind CSS
```bash
rails tailwindcss:install
```

### 3. Gerar Views do Devise
```bash
rails generate devise:views
```

### 4. Criar Controllers Customizados

**Devise Controllers:**
- `app/controllers/users/sessions_controller.rb`
- `app/controllers/users/passwords_controller.rb`
- `app/controllers/users/confirmations_controller.rb`
- `app/controllers/users/unlocks_controller.rb`

**Admin Controllers (Web):**
- `app/controllers/home_controller.rb`
- Atualizar controllers admin existentes para suportar HTML

### 5. Criar Views

**Layout:**
- `app/views/layouts/application.html.erb`
- `app/views/layouts/admin.html.erb`

**Home:**
- `app/views/home/index.html.erb`

**Devise:**
- `app/views/devise/sessions/new.html.erb` (Login)
- `app/views/devise/passwords/new.html.erb` (Forgot password)
- `app/views/devise/confirmations/new.html.erb` (Resend confirmation)

**Admin:**
- `app/views/admin/dashboard/index.html.erb`
- `app/views/admin/users/index.html.erb`
- `app/views/admin/users/show.html.erb`
- `app/views/admin/users/new.html.erb`
- `app/views/admin/users/edit.html.erb`

### 6. Atualizar Admin Controllers

Adicionar suporte para HTML em:
- `Admin::DashboardController`
- `Admin::UsersController`

### 7. Run Migrations
```bash
rails db:migrate
```

### 8. Atualizar Seeds
Confirmar email do admin automaticamente

### 9. Testar
```bash
rails s
# Visitar http://localhost:3000
```

---

## 📋 Features da Interface Web

### Login Page
- ✅ Email + Password
- ✅ "Remember me"
- ✅ "Forgot password?" link
- ✅ "Didn't receive confirmation?" link
- ✅ 2FA support (se ativado)

### Admin Dashboard
- ✅ Estatísticas de users
- ✅ Gráficos (total, por role, ativos, com 2FA)
- ✅ Lista de users recentes
- ✅ Lista de classification requests recentes
- ✅ Navegação rápida

### User Management
- ✅ Lista de users com filtros (role, status)
- ✅ Criar novo user
- ✅ Editar user (nome, email, role, status)
- ✅ Ativar/Desativar user
- ✅ Reset password
- ✅ Regenerar API token
- ✅ Ver histórico de login

### Permissions UI
- ✅ Selector de role visual
- ✅ Matriz de permissões
- ✅ Preview do que cada role pode fazer

### Email System
- ✅ Confirmação de conta
- ✅ Reset password
- ✅ Unlock account
- ✅ Email change confirmation
- ✅ Preview local com letter_opener

---

## 🎨 Design System (Tailwind)

### Colors
- Primary: Blue (#3B82F6)
- Success: Green (#10B981)
- Warning: Yellow (#F59E0B)
- Danger: Red (#EF4444)
- Admin: Purple (#8B5CF6)
- Manager: Orange (#F97316)
- Viewer: Gray (#6B7280)

### Components
- Buttons (primary, secondary, danger)
- Cards
- Tables
- Forms
- Alerts/Flash messages
- Modals
- Badges (roles, status)
- Avatars

---

## 🔐 Autenticação Flow

### Novo User (criado por Admin)
1. Admin cria user via interface
2. System envia email de confirmação
3. User clica no link do email (abre no browser)
4. User confirma e define password
5. User faz login
6. Se 2FA ativado → pede código
7. Acesso concedido

### Login Existente
1. User acede `/users/sign_in`
2. Insere email + password
3. Se 2FA → pede código OTP
4. Redirect para dashboard

### Forgot Password
1. User clica "Forgot password?"
2. Insere email
3. Recebe email com link (preview local)
4. Clica no link
5. Define nova password
6. Faz login

---

## 📧 Email Templates

### Confirmation Instructions
```
Welcome to Sector Classifier!

Please confirm your email address by clicking the link below:
[Confirm my account]

This link expires in 3 days.
```

### Reset Password
```
Someone requested a password reset for your account.

Click the link below to reset your password:
[Reset my password]

If you didn't request this, please ignore this email.
```

### Unlock Instructions
```
Your account has been locked due to too many failed login attempts.

Click the link below to unlock your account:
[Unlock my account]
```

---

## 🚀 Quick Start (Após Setup Completo)

```bash
# 1. Install gems
bundle install

# 2. Setup Tailwind
rails tailwindcss:install

# 3. Generate Devise views
rails generate devise:views

# 4. Run migrations
rails db:migrate

# 5. Seed admin user
rails db:seed

# 6. Start server
rails s

# 7. Open browser
open http://localhost:3000
```

---

## 📝 Notas Importantes

1. **Emails no Development**: Usa `letter_opener` - emails abrem automaticamente no browser
2. **Admin inicial**: Email confirmado automaticamente no seed
3. **Novos users**: Precisam confirmar email antes de fazer login
4. **2FA**: Opcional, pode ser ativado pelo próprio user
5. **API ainda funciona**: Endpoints `/api/v1/*` continuam a funcionar com API tokens

---

## ✨ Comandos Úteis

```bash
# Ver rotas
rails routes | grep users

# Ver emails enviados (letter_opener)
# Abrem automaticamente em http://localhost:3000/letter_opener

# Console Rails
rails c

# Ver users
User.all

# Confirmar email manualmente
user = User.find_by(email: 'admin@yourcompany.com')
user.confirm

# Reset password
user.update(password: 'NewPassword123!')
```

---

**Status Atual**: Configuração base completa. Pronto para criar views e testar! 🎉
