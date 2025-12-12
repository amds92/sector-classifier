# Async Processing and Webhook System Guide

## Overview

This guide documents the complete asynchronous processing system with webhook callbacks implemented in the Sector Classifier API.

### Key Features

- ✅ Asynchronous processing with Sidekiq and Redis
- ✅ Per-project queue management (1 active + up to 10 queued)
- ✅ Webhook delivery with automatic retry (3 attempts)
- ✅ HMAC SHA256 signature for security
- ✅ Real-time job status API
- ✅ Admin panel for configuration

---

## Table of Contents

1. [Architecture](#architecture)
2. [Setup](#setup)
3. [API Usage](#api-usage)
4. [Webhook Format](#webhook-format)
5. [Signature Verification](#signature-verification)
6. [Queue Management](#queue-management)
7. [Retry Logic](#retry-logic)
8. [Monitoring](#monitoring)
9. [Troubleshooting](#troubleshooting)
10. [Production Setup](#production-setup)

---

## Architecture

### System Flow

```
API Client
    ↓
POST /api/v1/semantic_search?async=true
    ↓
ProjectQueueManager
    ↓ (checks concurrency)
Sidekiq Queue
    ↓
ClassificationJob (background)
    ↓ (processes classification)
WebhookDeliveryService
    ↓ (3 retries with backoff)
Client Webhook URL
```

### Components

**Sidekiq Jobs:**
- `ClassificationJob`: Executes complete classification pipeline
- `WebhookRetryJob`: Handles webhook retry attempts

**Services:**
- `ProjectQueueManager`: Queue management and concurrency control
- `WebhookDeliveryService`: Webhook delivery with retry and signature

**Models:**
- `Project`: Webhook configuration and queue statistics
- `ClassificationRequest`: Job state tracking and webhook delivery

---

## Setup

### 1. Requirements

```bash
# Install Redis (macOS)
brew install redis
brew services start redis

# Or Docker
docker run -d -p 6379:6379 redis:alpine

# Install gems
bundle install
```

### 2. Environment Variables

```bash
# .env or environment
REDIS_URL=redis://localhost:6379/0  # Default if not set
```

### 3. Start Sidekiq

```bash
# Development
bundle exec sidekiq

# Production (with systemd/supervisor)
bundle exec sidekiq -e production -C config/sidekiq.yml
```

### 4. Configure Webhook in Admin

```
1. Access: http://localhost:3000/admin
2. Navigate: Projects → Edit Project
3. Configure:
   ☑ Enable Webhook Delivery
   Webhook URL: https://your-domain.com/webhook
   Max Queue Size: 10 (1-50)
4. Save
5. Copy Webhook Secret for signature verification
```

---

## API Usage

### Synchronous Mode (Default)

```bash
curl -X POST "http://localhost:3000/api/v1/semantic_search" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "items": [
      {
        "question": "Was brauchst du?",
        "answers": ["Fenster einbauen"]
      }
    ]
  }'
```

**Response (immediate):**
```json
{
  "results": [
    {
      "sector_name": "Fensterbau",
      "intent": "Install windows",
      "confidence": 0.95,
      "match": {
        "id": 1234,
        "name": "Fensterbau",
        "code": "43320",
        "category": "Construction & Renovation",
        "score": 1.0,
        "method": "direct"
      }
    }
  ],
  "timestamp": "2025-12-12T12:00:00Z"
}
```

### Asynchronous Mode

```bash
curl -X POST "http://localhost:3000/api/v1/semantic_search?async=true" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "items": [
      {
        "question": "Was brauchst du?",
        "answers": [
          "Fenster einbauen",
          "WLAN einrichten",
          "Heizung reparieren"
        ]
      }
    ]
  }'
```

**Response (immediate - 202 Accepted):**
```json
{
  "job_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "queued",
  "message": "Request queued for processing",
  "queue_position": 2,
  "status_url": "http://localhost:3000/api/v1/jobs/550e8400-e29b-41d4-a716-446655440000"
}
```

### Check Job Status

```bash
curl "http://localhost:3000/api/v1/jobs/550e8400-e29b-41d4-a716-446655440000" \
  -H "Authorization: Bearer YOUR_API_KEY"
```

**Response - Queued:**
```json
{
  "job_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "queued",
  "created_at": "2025-12-12T12:00:00Z",
  "queue_position": 2
}
```

**Response - Processing:**
```json
{
  "job_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "processing",
  "created_at": "2025-12-12T12:00:00Z",
  "started_at": "2025-12-12T12:00:05Z"
}
```

**Response - Completed:**
```json
{
  "job_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "completed",
  "created_at": "2025-12-12T12:00:00Z",
  "started_at": "2025-12-12T12:00:05Z",
  "completed_at": "2025-12-12T12:00:08Z",
  "processing_time_ms": 3000,
  "webhook_delivered": true,
  "result": {
    "results": [
      {
        "sector_name": "Fensterbau",
        "confidence": 0.95,
        "match": { ... }
      }
    ]
  }
}
```

**Response - Failed:**
```json
{
  "job_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "failed",
  "created_at": "2025-12-12T12:00:00Z",
  "started_at": "2025-12-12T12:00:05Z",
  "completed_at": "2025-12-12T12:00:08Z",
  "processing_time_ms": 3000,
  "error": "Elasticsearch connection timeout"
}
```

---

## Webhook Format

### HTTP Request

```http
POST https://your-domain.com/webhook HTTP/1.1
Host: your-domain.com
Content-Type: application/json
X-Webhook-Signature: sha256=abc123...
X-Job-ID: 550e8400-e29b-41d4-a716-446655440000
X-Project-ID: 42
User-Agent: SectorClassifier-Webhook/1.0

{
  "job_id": "550e8400-e29b-41d4-a716-446655440000",
  "project_id": 42,
  "status": "completed",
  "request_text": "{\"items\":[{\"question\":\"Was brauchst du?\",\"answers\":[\"Fenster einbauen\"]}]}",
  "result": {
    "results": [
      {
        "sector_name": "Fensterbau",
        "intent": "Install windows",
        "confidence": 0.95,
        "match": {
          "id": 1234,
          "name": "Fensterbau",
          "code": "43320",
          "category": "Construction & Renovation",
          "score": 1.0,
          "method": "direct"
        }
      }
    ],
    "timestamp": "2025-12-12T12:00:08Z"
  },
  "created_at": "2025-12-12T12:00:00Z",
  "started_at": "2025-12-12T12:00:05Z",
  "completed_at": "2025-12-12T12:00:08Z",
  "processing_time_ms": 3000,
  "timestamp": "2025-12-12T12:00:08Z"
}
```

### Important Headers

| Header | Description |
|--------|-------------|
| `X-Webhook-Signature` | HMAC SHA256 signature of payload |
| `X-Job-ID` | Unique job ID |
| `X-Project-ID` | Project ID |
| `Content-Type` | `application/json` |
| `User-Agent` | `SectorClassifier-Webhook/1.0` |

---

## Signature Verification

### Why Verify?

HMAC signature ensures that:
- Webhook came from Sector Classifier
- Payload wasn't modified in transit
- Protects against replay attacks

### How to Verify (Ruby)

```ruby
require 'openssl'

def verify_webhook_signature(payload, signature, secret)
  # Calculate expected HMAC
  expected_signature = OpenSSL::HMAC.hexdigest(
    OpenSSL::Digest.new('sha256'),
    secret,
    payload
  )
  
  # Remove 'sha256=' prefix if present
  received_signature = signature.sub(/^sha256=/, '')
  
  # Secure comparison against timing attacks
  ActiveSupport::SecurityUtils.secure_compare(
    expected_signature,
    received_signature
  )
end

# Usage in controller
class WebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token
  
  def receive
    payload = request.body.read
    signature = request.headers['X-Webhook-Signature']
    secret = ENV['WEBHOOK_SECRET']  # From admin panel
    
    unless verify_webhook_signature(payload, signature, secret)
      render json: { error: 'Invalid signature' }, status: :unauthorized
      return
    end
    
    # Process webhook
    data = JSON.parse(payload)
    # ... your logic here ...
    
    render json: { status: 'ok' }, status: :ok
  end
end
```

### How to Verify (Node.js)

```javascript
const crypto = require('crypto');

function verifyWebhookSignature(payload, signature, secret) {
  // Calculate expected HMAC
  const expectedSignature = crypto
    .createHmac('sha256', secret)
    .update(payload)
    .digest('hex');
  
  // Remove 'sha256=' prefix if present
  const receivedSignature = signature.replace(/^sha256=/, '');
  
  // Secure comparison
  return crypto.timingSafeEqual(
    Buffer.from(expectedSignature),
    Buffer.from(receivedSignature)
  );
}

// Usage in Express
app.post('/webhook', express.raw({ type: 'application/json' }), (req, res) => {
  const payload = req.body.toString();
  const signature = req.headers['x-webhook-signature'];
  const secret = process.env.WEBHOOK_SECRET;
  
  if (!verifyWebhookSignature(payload, signature, secret)) {
    return res.status(401).json({ error: 'Invalid signature' });
  }
  
  // Process webhook
  const data = JSON.parse(payload);
  // ... your logic here ...
  
  res.json({ status: 'ok' });
});
```

### How to Verify (Python)

```python
import hmac
import hashlib

def verify_webhook_signature(payload: bytes, signature: str, secret: str) -> bool:
    # Calculate expected HMAC
    expected_signature = hmac.new(
        secret.encode(),
        payload,
        hashlib.sha256
    ).hexdigest()
    
    # Remove 'sha256=' prefix if present
    received_signature = signature.replace('sha256=', '')
    
    # Secure comparison
    return hmac.compare_digest(expected_signature, received_signature)

# Usage in Flask
@app.route('/webhook', methods=['POST'])
def webhook():
    payload = request.get_data()
    signature = request.headers.get('X-Webhook-Signature')
    secret = os.environ['WEBHOOK_SECRET']
    
    if not verify_webhook_signature(payload, signature, secret):
        return jsonify({'error': 'Invalid signature'}), 401
    
    # Process webhook
    data = request.get_json()
    # ... your logic here ...
    
    return jsonify({'status': 'ok'}), 200
```

---

## Queue Management

### Concurrency Limits

- **1 active job** per project at a time
- **Up to 10 jobs queued** (configurable: 1-50)
- Jobs executed in FIFO order

### Scenarios

**Scenario 1: Slot Available**
```
State: 0 active jobs
Request: POST ?async=true
Action: Starts processing immediately
Response: status="processing"
```

**Scenario 2: Slot Occupied**
```
State: 1 active job
Request: POST ?async=true
Action: Adds to queue
Response: status="queued", queue_position=1
```

**Scenario 3: Queue Full**
```
State: 1 active + 10 queued
Request: POST ?async=true
Action: Rejects request
Response: 503 Service Unavailable
```

### Queue Full Rejection

```json
{
  "error": "Queue full",
  "message": "Project queue is full (max: 10)",
  "max_queue_size": 10,
  "current_active": 1,
  "current_queued": 10
}
```

### Queue Size Configuration

```ruby
# Via Admin UI
Project → Edit → Max Queue Size: 10

# Via Rails console
project = Project.find(1)
project.update(max_queue_size: 20)
```

---

## Retry Logic

### Configuration

- **Max Attempts**: 3 (including initial attempt)
- **Timeout per Attempt**: 10 seconds
- **Exponential Backoff**: 1s → 5s → 25s
- **Retry Codes**: 5xx, timeouts, network errors

### Retry Schedule

| Attempt | Wait | Timeout | Total Time |
|---------|------|---------|------------|
| 1 (initial) | 0s | 10s | 0-10s |
| 2 | 1s | 10s | 11-21s |
| 3 | 5s | 10s | 26-36s |
| 4 (final) | 25s | 10s | 61-71s |

### Response Codes

**Success (no retry):**
- `2xx`: Successful delivery

**Failure (with retry):**
- `5xx`: Server error
- Timeout: No response in 10s
- Network error: Connection refused, DNS failed, etc.

**Failure (no retry):**
- `4xx`: Client error (invalid URL, unauthorized, etc.)

### Delivery States

```ruby
# Database - classification_requests
webhook_delivered_at: timestamp or null
webhook_response_code: HTTP code or null
webhook_error: error message or null
webhook_retry_count: 0-3
```

---

## Monitoring

### Rails Console

```ruby
# Project statistics
project = Project.find(1)
project.active_jobs_count        # => 1
project.queued_requests.count    # => 3
project.queue_stats
# => { active: 1, queued: 3, available_slots: 0 }

# Check specific job
req = ClassificationRequest.find_by(job_id: 'abc-123')
req.job_status                   # => 'completed'
req.webhook_delivered?           # => true
req.processing_duration_ms       # => 2500
req.webhook_retry_count          # => 0

# Failed jobs
ClassificationRequest.failed.count
ClassificationRequest.failed.each do |req|
  puts "#{req.job_id}: #{req.error_message}"
end

# Failed webhook deliveries
ClassificationRequest.webhook_failed.each do |req|
  puts "#{req.job_id}: #{req.webhook_error}"
end
```

### Sidekiq Web UI

```ruby
# config/routes.rb
require 'sidekiq/web'

Rails.application.routes.draw do
  # Protect with authentication
  authenticate :user, ->(user) { user.admin? } do
    mount Sidekiq::Web => '/sidekiq'
  end
end
```

Access: `http://localhost:3000/sidekiq`

### Logs

```bash
# Sidekiq logs
tail -f log/sidekiq.log

# Application logs
tail -f log/development.log | grep "ClassificationJob\|WebhookDelivery"
```

**Useful log patterns:**
```
ClassificationJob: Starting job for request 123
ClassificationJob: Completed successfully for request 123
WebhookDelivery: Attempt 1/3 for request 123
WebhookDelivery: Success for request 123 (code: 200)
WebhookDelivery: Failed for request 123 (attempt 1/3): Timeout
ProjectQueueManager: Processing next in queue: request 124
```

---

## Troubleshooting

### Problem: Jobs don't process

**Symptoms:**
- Status stays `queued`
- Nothing in Sidekiq logs

**Checks:**
```bash
# Is Redis running?
redis-cli ping  # Should return PONG

# Is Sidekiq running?
ps aux | grep sidekiq

# Check Sidekiq queue
redis-cli
> LLEN queue:default
> LRANGE queue:default 0 10
```

**Solution:**
```bash
# Start Sidekiq
bundle exec sidekiq

# Check REDIS_URL variable
echo $REDIS_URL
```

### Problem: Webhooks always fail

**Symptoms:**
- `webhook_delivered: false`
- `webhook_retry_count: 3`
- Errors in logs

**Checks:**
```ruby
# Check configuration
project = Project.find(1)
project.webhook_enabled?   # Should be true
project.webhook_url        # Valid URL?
project.webhook_secret     # Present?

# Test webhook manually
require 'net/http'
uri = URI(project.webhook_url)
Net::HTTP.get_response(uri)
```

**Common issues:**
- Invalid or unreachable URL
- Firewall blocks requests
- Webhook server is offline
- Signature verification fails

### Problem: Queue always full

**Symptoms:**
- Getting 503 constantly
- `queue_position` always high

**Checks:**
```ruby
project = Project.find(1)
project.active_jobs_count      # Should return to 0
project.queued_requests.count  # Growing indefinitely?

# Check stuck jobs
ClassificationRequest.processing.where("started_at < ?", 5.minutes.ago)
```

**Solution:**
```ruby
# Free stuck slots
project.active_jobs_count = 0
project.save!

# Process next manually
ProjectQueueManager.process_next_for_project(project.id)

# Increase queue size
project.update(max_queue_size: 20)
```

### Problem: Classification takes too long

**Symptoms:**
- `processing_time_ms` > 30000 (30s)
- Frequent timeouts

**Checks:**
```ruby
# Check external services
- Is Elasticsearch responsive?
- Is OpenAI API slow?
- Is Semantic Validator server online?

# Performance logs
ClassificationRequest.completed
  .where("processing_time_ms > ?", 10000)
  .order(processing_time_ms: :desc)
  .limit(10)
```

**Solutions:**
- Optimize Elasticsearch queries
- Increase job timeout (config/sidekiq.yml)
- Consider caching for common results
- Scale external services

---

## Production Setup

### 1. Redis

```yaml
# config/sidekiq.yml
production:
  :concurrency: 10
  :queues:
    - default
    - mailers
  :timeout: 120
```

```bash
# Use managed Redis (AWS ElastiCache, Redis Cloud, etc.)
REDIS_URL=redis://prod-redis.example.com:6379/0
```

### 2. Sidekiq Systemd

```ini
# /etc/systemd/system/sidekiq.service
[Unit]
Description=Sidekiq
After=network.target

[Service]
Type=simple
WorkingDirectory=/var/www/sector-classifier
ExecStart=/usr/local/bin/bundle exec sidekiq -e production -C config/sidekiq.yml
User=deploy
Group=deploy
Restart=always
RestartSec=10

Environment=RAILS_ENV=production
Environment=REDIS_URL=redis://localhost:6379/0

[Install]
WantedBy=multi-user.target
```

```bash
# Enable and start
sudo systemctl enable sidekiq
sudo systemctl start sidekiq
sudo systemctl status sidekiq
```

### 3. Monitoring

**Health Checks:**
```ruby
# Health check endpoint
GET /sidekiq/stats.json

# Response
{
  "processed": 12345,
  "failed": 23,
  "busy": 5,
  "enqueued": 10,
  "scheduled": 2,
  "retries": 3,
  "dead": 1
}
```

**Alerts:**
- Queue > 100 jobs
- Failure rate > 5%
- Redis disconnected
- Sidekiq not responding

### 4. Security

```ruby
# Webhook URL must be HTTPS in production
validates :webhook_url, format: {
  with: /\Ahttps:\/\//,
  message: "must use HTTPS in production"
}, if: :production?

# Rate limiting on webhooks
# Prevent abuse if webhook is compromised
```

### 5. Backup and Recovery

```bash
# Backup Redis (contains job queue)
redis-cli --rdb /backup/dump.rdb

# If Redis fails:
# 1. Jobs in processing will be lost
# 2. Queued jobs will recover when Redis returns
# 3. Database has record of all requests

# Recovery
# 1. Restore Redis from backup
# 2. Reprocess failed jobs
ClassificationRequest.failed.each do |req|
  ClassificationJob.perform_async(req.id)
end
```

---

## Best Practices

### For API Clients

1. **Use Async Mode For:**
   - Requests with multiple services (>3)
   - Parallel processing of many requests
   - Integration with systems supporting webhooks

2. **Always Verify Webhook Signature**
   - Protects against forgery
   - Use secure comparison against timing attacks

3. **Implement Idempotency**
   - Use `job_id` for deduplication
   - Webhook may be resent on failure

4. **Respond Quickly to Webhook**
   - Accept webhook quickly (< 1s)
   - Process payload in background if needed
   - Avoid timeouts

5. **Polling as Backup**
   - If webhook fails, use GET /jobs/:id
   - Exponential backoff: 1s, 2s, 4s, 8s, 16s

### For Administrators

1. **Monitor Metrics:**
   - Webhook success rate
   - Average processing time
   - Queue size per project

2. **Configure Alerts:**
   - Queue full frequently
   - High webhook failure rate
   - Stuck jobs

3. **Optimize Configuration:**
   - Adjust `max_queue_size` per project
   - Increase Sidekiq concurrency if needed
   - Scale Redis in production

4. **Regular Maintenance:**
   - Clean dead Sidekiq jobs
   - Archive old requests
   - Monitor Redis memory usage

---

## Support

For questions or issues:

- **Documentation**: `/api-docs` (Swagger UI)
- **Email**: support@sector-classifier.com
- **Logs**: `log/sidekiq.log`, `log/production.log`
- **Monitoring**: `/sidekiq` (Sidekiq Web UI)

---

## Future Enhancements

- [ ] Real-time queue dashboard in admin
- [ ] "Test Webhook" button in admin
- [ ] Webhook delivery logs UI
- [ ] Manual job cancellation
- [ ] Priority levels (high/normal/low)
- [ ] Batch processing
- [ ] Customizable webhook retry per project
- [ ] Performance statistics per project
