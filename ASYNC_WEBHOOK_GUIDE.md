# Async Processing & Webhook System Guide

## Overview

Sistema de processamento assíncrono com webhooks para lidar com múltiplos projetos fazendo requests simultâneos de forma eficiente.

## Features

### ✅ Async Processing
- Sidekiq para processamento em background
- Redis para queue management
- Timeout de 120 segundos por job
- 3 tentativas automáticas em caso de falha

### ✅ Project-Level Queue Management
- **1 request ativo por projeto** de cada vez
- Queue de até 10 requests (configurável até 50)
- Requests adicionais ficam em queue até slot ficar livre
- Previne sobrecarga de um único projeto

### ✅ Webhook Delivery
- POST automático para webhook_url configurado
- HMAC SHA256 signature para segurança
- 3 tentativas com backoff exponencial (1s, 5s, 25s)
- Timeout de 10 segundos por tentativa

### ✅ Fallback Storage
- Resultados sempre guardados na DB
- Webhook é adicional, não obrigatório
- GET manual via API se webhook falhar

---

## API Usage

### 1. Async Request (Novo)

```bash
# POST with async=true parameter
curl -X POST http://localhost:3000/api/v1/semantic_search \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "async": true,
    "items": [
      {
        "question": "Was brauchst du?",
        "answers": ["Dachfenster ersetzen", "WLAN einrichten"]
      }
    ]
  }'

# Response: 202 Accepted
{
  "job_id": "abc-123-def-456",
  "status": "queued",
  "message": "Request queued for processing",
  "queue_position": 1,
  "status_url": "http://localhost:3000/api/v1/jobs/abc-123-def-456"
}
```

### 2. Check Job Status

```bash
# GET /api/v1/jobs/:job_id
curl http://localhost:3000/api/v1/jobs/abc-123-def-456 \
  -H "Authorization: Bearer YOUR_API_KEY"

# Response (completed):
{
  "job_id": "abc-123-def-456",
  "status": "completed",
  "created_at": "2025-12-12T12:00:00Z",
  "started_at": "2025-12-12T12:00:01Z",
  "completed_at": "2025-12-12T12:00:03Z",
  "processing_time_ms": 2000,
  "result": {
    "results": [...],
    "timestamp": "2025-12-12T12:00:03Z"
  },
  "webhook_delivered": true
}
```

### 3. Sync Request (Comportamento Atual)

```bash
# POST without async parameter (default behavior)
curl -X POST http://localhost:3000/api/v1/semantic_search \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "items": [...]
  }'

# Response: 200 OK (immediate)
{
  "results": [...]
}
```

---

## Webhook Configuration (Admin)

### 1. Configure Project Webhook

No admin panel, editar projeto:

```
Async Processing & Webhook Configuration
├─ Max Queue Size: 10 (1-50)
├─ ☑ Enable Webhook Delivery
├─ Webhook URL: https://client.com/api/webhooks/classifications
└─ Webhook Secret: ●●●●●●●●●●●●●●●● [Regenerate]
```

### 2. Webhook Payload Format

Quando job completa, POST é enviado para `webhook_url`:

```json
{
  "job_id": "abc-123-def-456",
  "project_id": 1,
  "status": "completed",
  "request_text": "{\"items\":[...]}",
  "result": {
    "results": [...],
    "timestamp": "2025-12-12T12:00:03Z",
    "processing_time": 2.5
  },
  "created_at": "2025-12-12T12:00:00Z",
  "started_at": "2025-12-12T12:00:01Z",
  "completed_at": "2025-12-12T12:00:03Z",
  "processing_time_ms": 2500,
  "timestamp": "2025-12-12T12:00:03Z"
}
```

**Headers:**
```
Content-Type: application/json
X-Webhook-Signature: abc123... (HMAC SHA256)
X-Job-ID: abc-123-def-456
X-Project-ID: 1
User-Agent: SectorClassifier-Webhook/1.0
```

### 3. Verify Webhook Signature

```ruby
# Ruby example
def verify_webhook(payload, signature, secret)
  expected = OpenSSL::HMAC.hexdigest('SHA256', secret, payload)
  Rack::Utils.secure_compare(signature, expected)
end

# Usage
payload = request.body.read
signature = request.headers['X-Webhook-Signature']
secret = 'YOUR_WEBHOOK_SECRET'

if verify_webhook(payload, signature, secret)
  # Process webhook
else
  # Reject (invalid signature)
end
```

```javascript
// Node.js example
const crypto = require('crypto');

function verifyWebhook(payload, signature, secret) {
  const expected = crypto
    .createHmac('sha256', secret)
    .update(payload)
    .digest('hex');
  
  return crypto.timingSafeEqual(
    Buffer.from(signature),
    Buffer.from(expected)
  );
}
```

---

## Job Statuses

| Status | Description |
|--------|-------------|
| `sync` | Request síncrono (default) |
| `queued` | Em queue aguardando processamento |
| `processing` | Sendo processado pelo Sidekiq |
| `completed` | Processamento completo (com ou sem webhook delivery) |
| `failed` | Falha no processamento (max retries atingido) |
| `rejected` | Rejeitado (queue cheia) |

---

## Queue Management Logic

### Flow:

```
1. Client → POST /api/v1/semantic_search?async=true
2. Check: Project tem slot livre?
   ├─ SIM → Processa imediatamente (active_jobs_count++)
   └─ NÃO → Check queue size
       ├─ Queue < max_queue_size → Adiciona à queue
       └─ Queue >= max_queue_size → Rejeita (503)
3. Sidekiq Job processa
4. POST webhook (se configurado)
5. Release slot (active_jobs_count--)
6. Processa próximo da queue (se existir)
```

### Concurrency Rules:

- **1 request ativo** por projeto
- **Max 10 requests em queue** (default, configurável)
- Requests processados em ordem FIFO (First In, First Out)
- Automatic retry em caso de falha (3x)

---

## Webhook Retry Logic

### Retry Schedule:

| Attempt | Delay | Total Time |
|---------|-------|------------|
| 1st | 0s | 0s |
| 2nd | 1s | 1s |
| 3rd | 5s | 6s |
| Final | 25s | 31s |

### Retry Conditions:

- HTTP timeout (> 10s)
- HTTP status code ≠ 2xx
- Network errors

### Max Retries Reached:

- Job status = `completed`
- Webhook error logged in DB
- Result disponível via GET `/api/v1/jobs/:job_id`

---

## Setup & Deployment

### 1. Install Dependencies

```bash
# Gemfile já atualizado com:
# gem "redis", ">= 4.0.1"
# gem "sidekiq", "~> 7.0"

bundle install
```

### 2. Run Migrations

```bash
rails db:migrate
```

### 3. Start Redis

```bash
# macOS (Homebrew)
brew services start redis

# Docker
docker run -d -p 6379:6379 redis:alpine

# Linux
sudo systemctl start redis
```

### 4. Start Sidekiq

```bash
# Development
bundle exec sidekiq

# Production (systemd example)
bundle exec sidekiq -e production -C config/sidekiq.yml
```

### 5. Configure Environment

```bash
# .env
REDIS_URL=redis://localhost:6379/0
```

---

## Monitoring

### Admin Dashboard

Adicionar estatísticas de queue (futura feature):

```
Project Statistics:
├─ Active Jobs: 1 / 1
├─ Queued Jobs: 3
├─ Completed (24h): 150
├─ Failed (24h): 2
└─ Avg Processing Time: 2.3s
```

### Sidekiq Web UI

```ruby
# config/routes.rb
require 'sidekiq/web'

mount Sidekiq::Web => '/sidekiq' # Proteger com autenticação!
```

### Database Queries

```ruby
# Check project queue
project = Project.find(1)
project.active_requests.count     # => 1
project.queued_requests.count     # => 3
project.queue_stats               # => { active_jobs: 1, queued_jobs: 3, ... }

# Check specific request
request = ClassificationRequest.find_by(job_id: 'abc-123')
request.job_status                # => 'completed'
request.webhook_delivered?        # => true
request.processing_duration_ms    # => 2500
```

---

## Error Handling

### Queue Full (503)

```json
{
  "error": "Queue full",
  "message": "Project queue is full (max: 10)",
  "max_queue_size": 10
}
```

**Solution:** Aguardar ou aumentar `max_queue_size` no projeto.

### Job Failed (Após 3 Retries)

Request status = `failed`, resultado guardado na DB com erro:

```json
{
  "job_id": "abc-123",
  "status": "failed",
  "error": "Elasticsearch connection timeout"
}
```

**Solution:** Verificar logs, corrigir issue, reenviar request.

### Webhook Delivery Failed (Após 3 Retries)

Job status = `completed`, webhook error guardado:

```ruby
request.webhook_delivered?  # => false
request.webhook_error       # => "HTTP 500: Internal Server Error"
request.webhook_response_code # => 500
```

**Solution:** 
1. Fix webhook endpoint
2. Resultado disponível via GET `/api/v1/jobs/:job_id`
3. Reenviar manualmente se necessário

---

## Best Practices

### 1. Webhook Endpoint

✅ **DO:**
- Responder com 2xx status code rapidamente (< 5s)
- Processar payload de forma assíncrona (própria queue)
- Verificar HMAC signature
- Implementar idempotência (processar job_id apenas 1x)
- Log todos os webhooks recebidos

❌ **DON'T:**
- Processar dados de forma síncrona (timeout)
- Retornar 5xx para erros de validação
- Ignorar signature verification
- Processar duplicate job_ids

### 2. Queue Size Configuration

```
Recommendations:
- Low traffic project: max_queue_size = 5-10
- Medium traffic: max_queue_size = 10-20
- High traffic: max_queue_size = 20-50
```

### 3. Monitoring

- Monitor Sidekiq queue size (alertar se > 100)
- Monitor failed jobs rate (alertar se > 5%)
- Monitor webhook delivery rate (alertar se < 95%)
- Monitor average processing time (alertar se > 10s)

---

## Testing

### 1. Test Async Request

```bash
# Terminal 1: Start Sidekiq
bundle exec sidekiq

# Terminal 2: Make async request
curl -X POST http://localhost:3000/api/v1/semantic_search?async=true \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"items": [{"question": "Test", "answers": []}]}'

# Response: job_id
# {"job_id":"abc-123",...}

# Check status
curl http://localhost:3000/api/v1/jobs/abc-123 \
  -H "Authorization: Bearer YOUR_API_KEY"
```

### 2. Test Webhook Delivery

```bash
# Use webhook.site or ngrok for testing
WEBHOOK_URL=https://webhook.site/your-unique-url

# Configure in admin panel or via console:
rails console
> project = Project.find(1)
> project.update!(
    webhook_enabled: true,
    webhook_url: 'https://webhook.site/...'
  )

# Make async request and check webhook.site
```

### 3. Test Queue Management

```ruby
# Rails console
project = Project.find(1)
project.update!(max_queue_size: 2)

# Create 5 requests (3 should be rejected)
5.times do |i|
  ClassificationRequest.create!(
    project: project,
    api_key: project.api_keys.first,
    request_text: "Test #{i}",
    job_status: 'queued'
  )
end

# Check queue
project.queued_requests.count # => 2
# Requests 3, 4, 5 should be rejected
```

---

## Troubleshooting

### Redis Connection Error

```
Error: Redis::CannotConnectError
```

**Solution:**
```bash
# Check Redis is running
redis-cli ping
# Should return: PONG

# Start Redis if not running
brew services start redis  # macOS
sudo systemctl start redis # Linux
```

### Sidekiq Not Processing Jobs

```
# Check Sidekiq is running
ps aux | grep sidekiq

# Check Sidekiq logs
tail -f log/sidekiq.log

# Restart Sidekiq
pkill -9 sidekiq
bundle exec sidekiq
```

### Webhook Not Delivered

```ruby
# Check webhook configuration
project = Project.find(1)
project.webhook_enabled?  # Should be true
project.webhook_url       # Should be valid HTTPS URL

# Check request webhook error
request = ClassificationRequest.find_by(job_id: 'abc-123')
request.webhook_error     # Check error message

# Manual webhook test
WebhookDeliveryService.new.deliver(request, request.meta_data)
```

---

## Production Deployment

### Systemd Service (Linux)

```ini
# /etc/systemd/system/sidekiq.service
[Unit]
Description=Sidekiq Background Worker
After=network.target

[Service]
Type=simple
User=deploy
WorkingDirectory=/var/www/sector-classifier
Environment=RAILS_ENV=production
ExecStart=/usr/local/bin/bundle exec sidekiq -e production -C config/sidekiq.yml
Restart=always

[Install]
WantedBy=multi-user.target
```

### Monitoring with Monit

```
check process sidekiq
  with pidfile /var/www/sector-classifier/tmp/pids/sidekiq.pid
  start program = "/bin/systemctl start sidekiq"
  stop program = "/bin/systemctl stop sidekiq"
  if totalmem > 500 MB then restart
  if does not exist then restart
```

---

## Future Enhancements

- [ ] Webhook retry UI no admin panel
- [ ] Queue statistics dashboard
- [ ] Webhook test button no admin
- [ ] Manual job cancellation
- [ ] Job priority levels (high/normal/low)
- [ ] Batch processing (múltiplos requests num único job)
- [ ] Rate limiting global (não só por projeto)
- [ ] Webhook delivery logs UI
- [ ] Email alerts para failed jobs

---

## Support

Para questões ou problemas:
1. Verificar logs: `log/sidekiq.log` e `log/production.log`
2. Verificar Sidekiq Web UI: `/sidekiq`
3. Verificar DB: `ClassificationRequest.failed.last(10)`
