# Sector Classifier - Production Deployment Guide

## Overview
This guide provides complete instructions for deploying the Sector Classifier application to a production server. This is a Ruby on Rails 7.1 application with multiple external dependencies.

**Estimated Setup Time:** 2-4 hours  
**Difficulty Level:** Intermediate to Advanced

---

## Table of Contents
1. [System Requirements](#system-requirements)
2. [Server Setup](#server-setup)
3. [Application Dependencies](#application-dependencies)
4. [Database Setup](#database-setup)
5. [Application Deployment](#application-deployment)
6. [Background Workers](#background-workers)
7. [Web Server Configuration](#web-server-configuration)
8. [SSL/HTTPS Setup](#ssl-https-setup)
9. [Environment Variables](#environment-variables)
10. [Email Configuration](#email-configuration)
11. [Monitoring & Logging](#monitoring--logging)
12. [Backup Strategy](#backup-strategy)
13. [Security Hardening](#security-hardening)
14. [Troubleshooting](#troubleshooting)

---

## System Requirements

### Operating System
- **Recommended:** Ubuntu 22.04 LTS or 24.04 LTS
- **Alternative:** Debian 11/12, CentOS 8/9, Rocky Linux 9

### Hardware (Minimum Production)
- **CPU:** 4 cores (8 recommended)
- **RAM:** 8GB (16GB recommended)
- **Storage:** 50GB SSD (100GB+ recommended)
- **Network:** 100 Mbps connection

### Software Stack
```
Ruby: 3.2.2
Rails: 7.1.6
Node.js: 18.x LTS or 20.x LTS
PostgreSQL: 14.x or 15.x
Redis: 7.x
Elasticsearch: 8.x
Nginx: 1.18+ (or Apache 2.4+)
```

---

## Server Setup

### 1. Initial Server Configuration

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install essential packages
sudo apt install -y build-essential git curl libssl-dev libreadline-dev \
  zlib1g-dev libpq-dev libsqlite3-dev libyaml-dev libxml2-dev libxslt1-dev \
  libcurl4-openssl-dev software-properties-common libffi-dev nodejs npm

# Create deploy user
sudo adduser deploy --disabled-password --gecos ""
sudo usermod -aG sudo deploy

# Setup SSH access for deploy user
sudo mkdir -p /home/deploy/.ssh
sudo cp ~/.ssh/authorized_keys /home/deploy/.ssh/
sudo chown -R deploy:deploy /home/deploy/.ssh
sudo chmod 700 /home/deploy/.ssh
sudo chmod 600 /home/deploy/.ssh/authorized_keys
```

### 2. Install Ruby

```bash
# Switch to deploy user
sudo su - deploy

# Install rbenv
git clone https://github.com/rbenv/rbenv.git ~/.rbenv
echo 'export PATH="$HOME/.rbenv/bin:$PATH"' >> ~/.bashrc
echo 'eval "$(rbenv init -)"' >> ~/.bashrc
source ~/.bashrc

# Install ruby-build
git clone https://github.com/rbenv/ruby-build.git ~/.rbenv/plugins/ruby-build

# Install Ruby 3.2.2
rbenv install 3.2.2
rbenv global 3.2.2

# Verify installation
ruby -v  # Should show ruby 3.2.2

# Install bundler
gem install bundler
```

### 3. Install Node.js & Yarn

```bash
# Install Node.js 20.x LTS
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install -y nodejs

# Install Yarn
sudo npm install -g yarn

# Verify
node -v  # Should show v20.x
yarn -v  # Should show 1.x
```

---

## Application Dependencies

### 1. PostgreSQL Database

```bash
# Install PostgreSQL
sudo apt install -y postgresql postgresql-contrib libpq-dev

# Start and enable PostgreSQL
sudo systemctl start postgresql
sudo systemctl enable postgresql

# Create database user
sudo -u postgres createuser -s deploy
sudo -u postgres psql -c "ALTER USER deploy WITH PASSWORD 'SECURE_PASSWORD_HERE';"

# Create production database
sudo -u postgres createdb sector_classifier_production -O deploy
```

### 2. Redis

```bash
# Install Redis
sudo apt install -y redis-server

# Configure Redis
sudo nano /etc/redis/redis.conf
# Set: maxmemory 2gb
# Set: maxmemory-policy allkeys-lru
# Set: bind 127.0.0.1 ::1

# Start and enable Redis
sudo systemctl start redis-server
sudo systemctl enable redis-server

# Verify
redis-cli ping  # Should return PONG
```

### 3. Elasticsearch

```bash
# Import Elasticsearch GPG Key
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | sudo gpg --dearmor -o /usr/share/keyrings/elasticsearch-keyring.gpg

# Add repository
echo "deb [signed-by=/usr/share/keyrings/elasticsearch-keyring.gpg] https://artifacts.elastic.co/packages/8.x/apt stable main" | sudo tee /etc/apt/sources.list.d/elastic-8.x.list

# Install Elasticsearch
sudo apt update
sudo apt install -y elasticsearch

# Configure Elasticsearch
sudo nano /etc/elasticsearch/elasticsearch.yml
# Uncomment and set:
#   cluster.name: sector-classifier
#   node.name: node-1
#   network.host: 127.0.0.1
#   discovery.type: single-node
#   xpack.security.enabled: false  # For internal use only

# Set JVM heap size (half of available RAM, max 32GB)
sudo nano /etc/elasticsearch/jvm.options.d/heap.options
# Add:
#   -Xms4g
#   -Xmx4g

# Start and enable Elasticsearch
sudo systemctl daemon-reload
sudo systemctl start elasticsearch
sudo systemctl enable elasticsearch

# Wait for Elasticsearch to start (takes ~30 seconds)
sleep 30

# Verify
curl -X GET "localhost:9200/"
# Should return JSON with cluster info
```

### 4. Ollama (AI/ML Service)

```bash
# Install Ollama
curl -fsSL https://ollama.com/install.sh | sh

# Pull required models
ollama pull nomic-embed-text
ollama pull llama3.2:1b

# Create systemd service
sudo nano /etc/systemd/system/ollama.service
```

**Ollama systemd service file:**
```ini
[Unit]
Description=Ollama Service
After=network.target

[Service]
Type=simple
User=deploy
WorkingDirectory=/home/deploy
ExecStart=/usr/local/bin/ollama serve
Restart=always
RestartSec=10
Environment="OLLAMA_HOST=127.0.0.1:11434"

[Install]
WantedBy=multi-user.target
```

```bash
# Start and enable Ollama
sudo systemctl daemon-reload
sudo systemctl start ollama
sudo systemctl enable ollama

# Verify
curl http://localhost:11434/api/tags
```

---

## Database Setup

### 1. Environment-specific Configuration

```bash
# Create application directory
sudo mkdir -p /var/www/sector-classifier
sudo chown -R deploy:deploy /var/www/sector-classifier
cd /var/www/sector-classifier
```

### 2. Database Migration

After deploying the application (see next section), run:

```bash
cd /var/www/sector-classifier/current
RAILS_ENV=production bundle exec rails db:create
RAILS_ENV=production bundle exec rails db:migrate
RAILS_ENV=production bundle exec rails db:seed  # If needed
```

---

## Application Deployment

### 1. Clone Repository

```bash
# As deploy user
cd /var/www/sector-classifier
git clone YOUR_REPOSITORY_URL .
# Or use Capistrano for automated deployment
```

### 2. Install Dependencies

```bash
cd /var/www/sector-classifier

# Install Ruby gems
bundle config set --local deployment 'true'
bundle config set --local without 'development test'
bundle install

# Install Node packages
yarn install --frozen-lockfile

# Precompile assets
RAILS_ENV=production bundle exec rails assets:precompile
```

### 3. Create Required Directories

```bash
mkdir -p log tmp/pids tmp/cache tmp/sockets public/uploads
chmod -R 755 log tmp public/uploads
```

---

## Background Workers

### 1. Sidekiq Configuration

Create systemd service for Sidekiq:

```bash
sudo nano /etc/systemd/system/sidekiq.service
```

**Sidekiq systemd service:**
```ini
[Unit]
Description=Sidekiq Background Worker
After=network.target redis-server.service postgresql.service

[Service]
Type=simple
User=deploy
WorkingDirectory=/var/www/sector-classifier/current
ExecStart=/home/deploy/.rbenv/shims/bundle exec sidekiq -e production -C config/sidekiq.yml
Restart=always
RestartSec=10

Environment=RAILS_ENV=production
Environment=REDIS_URL=redis://localhost:6379/0

StandardOutput=append:/var/www/sector-classifier/current/log/sidekiq.log
StandardError=append:/var/www/sector-classifier/current/log/sidekiq.log

[Install]
WantedBy=multi-user.target
```

```bash
# Enable and start Sidekiq
sudo systemctl daemon-reload
sudo systemctl enable sidekiq
sudo systemctl start sidekiq

# Check status
sudo systemctl status sidekiq
```

---

## Web Server Configuration

### Option A: Nginx (Recommended)

```bash
# Install Nginx
sudo apt install -y nginx

# Create configuration
sudo nano /etc/nginx/sites-available/sector-classifier
```

**Nginx configuration:**
```nginx
upstream sector_classifier {
    server unix:///var/www/sector-classifier/current/tmp/sockets/puma.sock fail_timeout=0;
}

server {
    listen 80;
    server_name your-domain.com www.your-domain.com;
    
    # Redirect HTTP to HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name your-domain.com www.your-domain.com;
    
    root /var/www/sector-classifier/current/public;
    
    # SSL Configuration (after certbot setup)
    ssl_certificate /etc/letsencrypt/live/your-domain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/your-domain.com/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;
    
    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
    add_header Content-Security-Policy "default-src 'self' https: data: 'unsafe-inline' 'unsafe-eval';" always;
    
    # Logging
    access_log /var/log/nginx/sector-classifier-access.log;
    error_log /var/log/nginx/sector-classifier-error.log;
    
    # Client max body size
    client_max_body_size 10M;
    
    # Try to serve static files directly
    location ^~ /assets/ {
        gzip_static on;
        expires max;
        add_header Cache-Control public;
    }
    
    location = /favicon.ico {
        access_log off;
        log_not_found off;
    }
    
    location = /robots.txt {
        access_log off;
        log_not_found off;
    }
    
    # API Documentation
    location /api-docs {
        try_files $uri @puma;
    }
    
    # Pass requests to Puma
    location / {
        try_files $uri $uri/index.html $uri.html @puma;
    }
    
    location @puma {
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header Host $http_host;
        proxy_redirect off;
        proxy_pass http://sector_classifier;
        
        # Timeouts
        proxy_connect_timeout 600;
        proxy_send_timeout 600;
        proxy_read_timeout 600;
        send_timeout 600;
    }
    
    # Health check endpoint
    location /up {
        access_log off;
        try_files $uri @puma;
    }
}
```

```bash
# Enable site
sudo ln -s /etc/nginx/sites-available/sector-classifier /etc/nginx/sites-enabled/
sudo rm /etc/nginx/sites-enabled/default  # Remove default site

# Test configuration
sudo nginx -t

# Restart Nginx
sudo systemctl restart nginx
sudo systemctl enable nginx
```

### Puma Configuration

Create systemd service for Puma:

```bash
sudo nano /etc/systemd/system/puma.service
```

**Puma systemd service:**
```ini
[Unit]
Description=Puma HTTP Server
After=network.target

[Service]
Type=simple
User=deploy
WorkingDirectory=/var/www/sector-classifier/current

ExecStart=/home/deploy/.rbenv/shims/bundle exec puma -C config/puma.rb
Restart=always
RestartSec=10

Environment=RAILS_ENV=production
Environment=RAILS_LOG_TO_STDOUT=enabled

StandardOutput=append:/var/www/sector-classifier/current/log/puma.log
StandardError=append:/var/www/sector-classifier/current/log/puma.log

[Install]
WantedBy=multi-user.target
```

**Create/Update config/puma.rb:**
```ruby
# config/puma.rb
max_threads_count = ENV.fetch("RAILS_MAX_THREADS") { 5 }
min_threads_count = ENV.fetch("RAILS_MIN_THREADS") { max_threads_count }
threads min_threads_count, max_threads_count

port ENV.fetch("PORT") { 3000 } if ENV["PORT"]
bind "unix:///var/www/sector-classifier/current/tmp/sockets/puma.sock"

environment ENV.fetch("RAILS_ENV") { "production" }
pidfile ENV.fetch("PIDFILE") { "tmp/pids/server.pid" }

workers ENV.fetch("WEB_CONCURRENCY") { 2 }
preload_app!

plugin :tmp_restart
```

```bash
# Start Puma
sudo systemctl daemon-reload
sudo systemctl enable puma
sudo systemctl start puma

# Check status
sudo systemctl status puma
```

---

## SSL/HTTPS Setup

### Using Let's Encrypt (Free)

```bash
# Install Certbot
sudo apt install -y certbot python3-certbot-nginx

# Obtain certificate
sudo certbot --nginx -d your-domain.com -d www.your-domain.com

# Test auto-renewal
sudo certbot renew --dry-run

# Certificates will auto-renew via systemd timer
sudo systemctl status certbot.timer
```

---

## Environment Variables

Create production environment file:

```bash
sudo nano /var/www/sector-classifier/current/.env.production
```

**Required environment variables:**
```bash
# Rails
RAILS_ENV=production
RACK_ENV=production
SECRET_KEY_BASE=generate_with_rails_secret

# Database
DATABASE_URL=postgresql://deploy:PASSWORD@localhost/sector_classifier_production

# Redis
REDIS_URL=redis://localhost:6379/0

# Elasticsearch
ELASTICSEARCH_URL=http://localhost:9200

# Ollama AI
OLLAMA_HOST=http://localhost:11434
EMBEDDING_MODEL=nomic-embed-text
GENERATIVE_MODEL=llama3.2:1b

# External Services
OPENAI_API_KEY=your_openai_api_key_here
SEMANTIC_VALIDATOR_URL=http://your-validator-service-url

# Email (SMTP)
SMTP_ADDRESS=smtp.example.com
SMTP_PORT=587
SMTP_DOMAIN=your-domain.com
SMTP_USERNAME=your-smtp-username
SMTP_PASSWORD=your-smtp-password
SMTP_AUTHENTICATION=plain
SMTP_ENABLE_STARTTLS_AUTO=true

# Email addresses
MAILER_FROM=noreply@your-domain.com
SUPPORT_EMAIL=support@your-domain.com

# Application
RAILS_LOG_LEVEL=info
RAILS_SERVE_STATIC_FILES=true
RAILS_LOG_TO_STDOUT=enabled

# Security
OTP_SECRET_ENCRYPTION_KEY=generate_32_byte_hex_key

# Thresholds and limits
SEMANTIC_MIN_VECTOR_SCORE=0.82
SEMANTIC_MIN_DIRECT_SCORE=0.65
MAX_SECTORS_PER_REQUEST=15

# Host
RAILS_HOSTNAME=your-domain.com
```

**Generate secrets:**
```bash
# Generate SECRET_KEY_BASE
cd /var/www/sector-classifier/current
RAILS_ENV=production bundle exec rails secret

# Generate OTP encryption key (32 bytes hex)
ruby -e "require 'securerandom'; puts SecureRandom.hex(32)"
```

**Set proper permissions:**
```bash
sudo chmod 600 /var/www/sector-classifier/current/.env.production
sudo chown deploy:deploy /var/www/sector-classifier/current/.env.production
```

---

## Email Configuration

### Option 1: Using SendGrid

```bash
# In .env.production
SMTP_ADDRESS=smtp.sendgrid.net
SMTP_PORT=587
SMTP_USERNAME=apikey
SMTP_PASSWORD=your_sendgrid_api_key
```

### Option 2: Using AWS SES

```bash
# In .env.production
SMTP_ADDRESS=email-smtp.us-east-1.amazonaws.com
SMTP_PORT=587
SMTP_USERNAME=your_ses_smtp_username
SMTP_PASSWORD=your_ses_smtp_password
```

### Option 3: Using Mailgun

```bash
# In .env.production
SMTP_ADDRESS=smtp.mailgun.org
SMTP_PORT=587
SMTP_USERNAME=postmaster@your-domain.com
SMTP_PASSWORD=your_mailgun_password
```

### Test Email Configuration

```bash
cd /var/www/sector-classifier/current
RAILS_ENV=production bundle exec rails console

# In Rails console:
ActionMailer::Base.mail(
  from: ENV['MAILER_FROM'],
  to: 'test@example.com',
  subject: 'Test Email',
  body: 'If you receive this, email is working!'
).deliver_now
```

---

## Monitoring & Logging

### 1. Log Management

```bash
# Install logrotate configuration
sudo nano /etc/logrotate.d/sector-classifier
```

**Logrotate configuration:**
```
/var/www/sector-classifier/current/log/*.log {
    daily
    rotate 30
    compress
    delaycompress
    missingok
    notifempty
    copytruncate
    su deploy deploy
}
```

### 2. Application Monitoring

#### Install Monit (Process Monitoring)

```bash
# Install Monit
sudo apt install -y monit

# Configure Monit
sudo nano /etc/monit/conf.d/sector-classifier
```

**Monit configuration:**
```
check process puma with pidfile /var/www/sector-classifier/current/tmp/pids/server.pid
  start program = "/usr/bin/systemctl start puma"
  stop program = "/usr/bin/systemctl stop puma"
  if cpu > 80% for 2 cycles then restart
  if totalmem > 1.5 GB for 5 cycles then restart
  if failed host 127.0.0.1 port 3000 protocol http request "/up" then restart
  if 3 restarts within 5 cycles then timeout

check process sidekiq matching "sidekiq"
  start program = "/usr/bin/systemctl start sidekiq"
  stop program = "/usr/bin/systemctl stop sidekiq"
  if cpu > 60% for 2 cycles then alert
  if totalmem > 1.0 GB for 5 cycles then restart
  if 3 restarts within 5 cycles then timeout

check process redis with pidfile /var/run/redis/redis-server.pid
  start program = "/usr/bin/systemctl start redis-server"
  stop program = "/usr/bin/systemctl stop redis-server"
  if failed host 127.0.0.1 port 6379 then restart

check process postgresql with pidfile /var/run/postgresql/14-main.pid
  start program = "/usr/bin/systemctl start postgresql"
  stop program = "/usr/bin/systemctl stop postgresql"
  if failed host 127.0.0.1 port 5432 then restart

check process elasticsearch matching "elasticsearch"
  start program = "/usr/bin/systemctl start elasticsearch"
  stop program = "/usr/bin/systemctl stop elasticsearch"
  if failed host 127.0.0.1 port 9200 then restart
```

```bash
# Test and start Monit
sudo monit -t
sudo systemctl restart monit
sudo systemctl enable monit

# View status
sudo monit status
```

### 3. Performance Monitoring (Optional)

Consider installing:
- **New Relic**: Application performance monitoring
- **Datadog**: Infrastructure and application monitoring
- **Sentry**: Error tracking and monitoring

---

## Backup Strategy

### 1. Database Backups

```bash
# Create backup script
sudo nano /usr/local/bin/backup-database.sh
```

**Backup script:**
```bash
#!/bin/bash
BACKUP_DIR="/var/backups/sector-classifier"
DATE=$(date +%Y%m%d_%H%M%S)
DB_NAME="sector_classifier_production"

mkdir -p $BACKUP_DIR

# PostgreSQL backup
pg_dump $DB_NAME | gzip > $BACKUP_DIR/db_$DATE.sql.gz

# Redis backup
cp /var/lib/redis/dump.rdb $BACKUP_DIR/redis_$DATE.rdb

# Keep only last 30 days of backups
find $BACKUP_DIR -type f -mtime +30 -delete

echo "Backup completed: $DATE"
```

```bash
# Make executable
sudo chmod +x /usr/local/bin/backup-database.sh

# Setup cron job (daily at 2 AM)
sudo crontab -e
# Add:
0 2 * * * /usr/local/bin/backup-database.sh >> /var/log/sector-classifier-backup.log 2>&1
```

### 2. Application Files Backup

```bash
# Backup uploads and logs
sudo nano /usr/local/bin/backup-files.sh
```

**File backup script:**
```bash
#!/bin/bash
BACKUP_DIR="/var/backups/sector-classifier"
DATE=$(date +%Y%m%d_%H%M%S)
APP_DIR="/var/www/sector-classifier/current"

mkdir -p $BACKUP_DIR

# Backup uploads
tar -czf $BACKUP_DIR/uploads_$DATE.tar.gz -C $APP_DIR public/uploads

# Backup logs
tar -czf $BACKUP_DIR/logs_$DATE.tar.gz -C $APP_DIR log

# Keep only last 7 days
find $BACKUP_DIR -name "uploads_*" -mtime +7 -delete
find $BACKUP_DIR -name "logs_*" -mtime +7 -delete
```

---

## Security Hardening

### 1. Firewall Configuration

```bash
# Install UFW
sudo apt install -y ufw

# Default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow SSH
sudo ufw allow 22/tcp

# Allow HTTP/HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Enable firewall
sudo ufw enable

# Check status
sudo ufw status
```

### 2. Fail2Ban (Brute Force Protection)

```bash
# Install Fail2Ban
sudo apt install -y fail2ban

# Create configuration
sudo nano /etc/fail2ban/jail.local
```

**Fail2Ban configuration:**
```ini
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5

[sshd]
enabled = true
port = 22
logpath = /var/log/auth.log

[nginx-http-auth]
enabled = true
port = http,https
logpath = /var/log/nginx/sector-classifier-error.log
```

```bash
# Start Fail2Ban
sudo systemctl restart fail2ban
sudo systemctl enable fail2ban
```

### 3. Automatic Security Updates

```bash
# Install unattended-upgrades
sudo apt install -y unattended-upgrades

# Configure
sudo dpkg-reconfigure -plow unattended-upgrades
```

---

## Troubleshooting

### Common Issues

#### 1. Application won't start
```bash
# Check logs
tail -f /var/www/sector-classifier/current/log/production.log
tail -f /var/www/sector-classifier/current/log/puma.log

# Check service status
sudo systemctl status puma
sudo systemctl status sidekiq
```

#### 2. Database connection issues
```bash
# Test PostgreSQL connection
psql -U deploy -d sector_classifier_production -h localhost

# Check PostgreSQL logs
sudo tail -f /var/log/postgresql/postgresql-14-main.log
```

#### 3. Redis not responding
```bash
# Check Redis status
sudo systemctl status redis-server

# Test connection
redis-cli ping

# Check Redis logs
sudo tail -f /var/log/redis/redis-server.log
```

#### 4. Elasticsearch issues
```bash
# Check Elasticsearch status
curl -X GET "localhost:9200/_cluster/health?pretty"

# Check logs
sudo tail -f /var/log/elasticsearch/sector-classifier.log

# Restart if needed
sudo systemctl restart elasticsearch
```

#### 5. Sidekiq jobs not processing
```bash
# Check Sidekiq status
sudo systemctl status sidekiq

# Check Sidekiq logs
tail -f /var/www/sector-classifier/current/log/sidekiq.log

# Monitor Sidekiq web UI (if enabled)
# Add to routes.rb:
# mount Sidekiq::Web => '/sidekiq'
```

---

## Post-Deployment Checklist

- [ ] All services running (puma, sidekiq, redis, postgresql, elasticsearch, ollama)
- [ ] Nginx configured and SSL certificates installed
- [ ] Environment variables set correctly
- [ ] Database migrated successfully
- [ ] Static assets precompiled and serving
- [ ] Email delivery working
- [ ] Webhooks configured and tested
- [ ] Backups scheduled and tested
- [ ] Monitoring configured (Monit/Fail2Ban)
- [ ] Firewall rules active
- [ ] Application accessible via domain
- [ ] Health check endpoint responding: https://your-domain.com/up
- [ ] API docs accessible: https://your-domain.com/api-docs
- [ ] Landing page loading: https://your-domain.com
- [ ] Admin panel accessible: https://your-domain.com/admin
- [ ] B2B lead form working
- [ ] Async job processing tested
- [ ] Logs rotating properly

---

## Maintenance Commands

### Restart All Services
```bash
sudo systemctl restart puma sidekiq nginx postgresql redis-server elasticsearch ollama
```

### View All Logs
```bash
# Application
tail -f /var/www/sector-classifier/current/log/production.log

# Puma
tail -f /var/www/sector-classifier/current/log/puma.log

# Sidekiq
tail -f /var/www/sector-classifier/current/log/sidekiq.log

# Nginx
tail -f /var/log/nginx/sector-classifier-error.log

# System
journalctl -f
```

### Database Console
```bash
cd /var/www/sector-classifier/current
RAILS_ENV=production bundle exec rails dbconsole
```

### Rails Console
```bash
cd /var/www/sector-classifier/current
RAILS_ENV=production bundle exec rails console
```

### Clear Cache
```bash
cd /var/www/sector-classifier/current
RAILS_ENV=production bundle exec rails tmp:cache:clear
```

---

## Support Contacts

For deployment issues, contact:
- **Developer Team**: [Your contact info]
- **System Administrator**: [Sysadmin contact]
- **Emergency**: [Emergency contact]

---

## Additional Resources

- Rails Guides: https://guides.rubyonrails.org/
- Nginx Documentation: https://nginx.org/en/docs/
- PostgreSQL Docs: https://www.postgresql.org/docs/
- Redis Documentation: https://redis.io/documentation
- Elasticsearch Guide: https://www.elastic.co/guide/
- Sidekiq Wiki: https://github.com/sidekiq/sidekiq/wiki

---

**Last Updated:** December 12, 2025  
**Version:** 1.0  
**Application Version:** Production-ready
