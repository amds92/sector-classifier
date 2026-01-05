# Sector Classifier - Complete Guide

## Table of Contents
1. [Overview](#overview)
2. [What It Does](#what-it-does)
3. [Quick Start](#quick-start)
4. [Authentication](#authentication)
5. [API Endpoints](#api-endpoints)
6. [Industry Management](#industry-management)
7. [Projects & Access Control](#projects--access-control)
8. [Examples](#examples)
9. [Configuration](#configuration)
10. [Troubleshooting](#troubleshooting)

---

## Overview

**Sector Classifier** is an AI-powered API service that automatically classifies business inquiries into industry sectors. It uses semantic search, vector embeddings, and LLM-based analysis to match customer requests to the right business category.

### Key Features
- 🤖 **AI-Powered Classification**: Uses Ollama embeddings + LLM for intelligent sector detection
- 🔍 **Multi-Stage Matching**: Vector search → Text search → Direct matching fallback
- 🎯 **High Accuracy**: Confidence scoring and validation
- 🏢 **Multi-Project Support**: Isolate industries per project/client
- 🔐 **API Key Authentication**: Secure access with project-scoped keys
- ⚡ **Async Processing**: Queue support for batch operations
- 📊 **Request Logging**: Track all classifications for debugging

---

## What It Does

### The Problem
When customers submit inquiries like:
- "I need a new heating system installed"
- "Looking for solar panel installation"
- "Need bathroom renovation"

You need to route them to the correct business category (HVAC, Solar Energy, Plumbing, etc.)

### The Solution
Send the inquiry text to the API → Get back the matched industry with confidence score.

**Example:**
```bash
curl -X POST https://api.example.com/api/v1/semantic_search \
  -H "X-Api-Key: your-api-key" \
  -H "Content-Type: application/json" \
  -d '{
    "text": "I need a new heating system installed"
  }'
```

**Response:**
```json
{
  "sector_name": "Heating Installation",
  "intent": "heating system installation",
  "confidence": 0.95,
  "match": {
    "industry": {
      "id": 42,
      "name": "HVAC Services",
      "code": "HVAC",
      "category": "Home Services",
      "external_id": "HVAC-001"
    },
    "score": 0.95
  }
}
```

---

## Quick Start

### 1. Setup (Development)

```bash
# Clone and install
git clone <repo-url> sector-classifier
cd sector-classifier
bundle install

# Setup database
rails db:create db:migrate

# Setup Ollama (for embeddings)
# Install from https://ollama.ai
ollama pull nomic-embed-text

# Start services
rails s
sidekiq -C config/sidekiq.yml  # Optional: for async processing
```

### 2. Create Your First Project

```ruby
# Rails console
rails c

# Create project
project = Project.create!(
  name: "My Business",
  status: "active",
  max_queue_size: 100
)

# Create API key
api_key = project.api_keys.create!(
  name: "Production Key",
  status: "active"
)

puts "Your API Key: #{api_key.token}"
# => "sk_abc123..."
```

### 3. Import Industries

**Option A: Via Web UI**
1. Login at `/admin/users/sign_in`
2. Navigate to Projects → Your Project → Industries
3. Upload CSV or paste JSON

**Option B: Via Rails Console**
```ruby
project = Project.find_by(name: "My Business")

Industry.create!([
  {
    project: project,
    name: "HVAC Services",
    code: "HVAC",
    description: "Heating, ventilation, and air conditioning",
    external_id: "HVAC-001",
    search_terms: ["heating", "cooling", "AC", "furnace"],
    category: "Home Services"
  },
  {
    project: project,
    name: "Solar Energy",
    code: "SOLAR",
    description: "Solar panel installation and maintenance",
    external_id: "SOLAR-001",
    search_terms: ["solar panels", "photovoltaic", "renewable energy"],
    category: "Energy"
  }
])
```

### 4. Generate Embeddings

```bash
# Rebuild embeddings for all industries
DISABLE_SPRING=1 rails embeddings:rebuild

# Or for specific project
DISABLE_SPRING=1 rails embeddings:rebuild[PROJECT_ID]
```

### 5. Test the API

```bash
curl -X POST http://localhost:3000/api/v1/semantic_search \
  -H "X-Api-Key: sk_abc123..." \
  -H "Content-Type: application/json" \
  -d '{
    "text": "I need solar panels for my roof"
  }'
```

---

## Authentication

### API Key Authentication

All API requests require an API key sent via:
- **Header (Recommended)**: `X-Api-Key: sk_abc123...`
- **Query parameter**: `?api_key=sk_abc123...`

### Creating API Keys

**Via Admin UI:**
1. Login → Projects → Select Project
2. API Keys tab → "New API Key"
3. Copy the generated key (shown only once)

**Via Rails Console:**
```ruby
project = Project.find(1)
key = project.api_keys.create!(name: "My Key", status: "active")
puts key.token  # sk_...
```

### Key Management

```ruby
# Deactivate key
api_key.update!(status: "inactive")

# Check last used
api_key.last_used_at

# Expire key
api_key.update!(expires_at: 30.days.from_now)
```

---

## API Endpoints

### 1. Semantic Search (Primary Endpoint)

**Endpoint:** `POST /api/v1/semantic_search`

**Headers:**
```
X-Api-Key: your-api-key
Content-Type: application/json
```

#### Single Item Classification

**Request:**
```json
{
  "text": "I need bathroom renovation with new tiles"
}
```

**Response:**
```json
{
  "sector_name": "Bathroom Renovation",
  "intent": "bathroom renovation with tiles",
  "confidence": 0.92,
  "match": {
    "industry": {
      "id": 15,
      "name": "Bathroom Remodeling",
      "code": "BATH",
      "description": "Bathroom renovation and remodeling services",
      "external_id": "BATH-001",
      "category": "Home Improvement"
    },
    "score": 0.92
  }
}
```

#### Batch Classification

**Request:**
```json
{
  "items": [
    {
      "question": "What service do you need?",
      "answer": "Solar panel installation"
    },
    {
      "question": "Project details",
      "answer": "Need new heating system for 3-bedroom house"
    }
  ]
}
```

**Response:**
```json
{
  "results": [
    {
      "sector_name": "Solar Installation",
      "intent": "solar panel installation",
      "confidence": 0.95,
      "match": { "industry": { ... }, "score": 0.95 }
    },
    {
      "sector_name": "Heating Services",
      "intent": "heating system installation",
      "confidence": 0.93,
      "match": { "industry": { ... }, "score": 0.93 }
    }
  ]
}
```

#### Async Processing (for large batches)

**Request:**
```json
{
  "async": true,
  "items": [ ... ]
}
```

**Response (202 Accepted):**
```json
{
  "job_id": "job_abc123",
  "status": "queued",
  "message": "Request queued for processing",
  "queue_position": 3,
  "status_url": "/api/v1/jobs/job_abc123"
}
```

### 2. Job Status

**Endpoint:** `GET /api/v1/jobs/:job_id`

**Response:**
```json
{
  "job_id": "job_abc123",
  "status": "completed",
  "results": [ ... ],
  "created_at": "2026-01-05T10:30:00Z",
  "completed_at": "2026-01-05T10:30:15Z"
}
```

### 3. Legacy Classify Endpoint

**Endpoint:** `POST /api/v1/classify`

Simple text classification (deprecated, use `/semantic_search` instead)

---

## Industry Management

### Industry Fields

| Field | Required | Description | Example |
|-------|----------|-------------|---------|
| `name` | ✅ | Display name | "HVAC Services" |
| `code` | ✅ | Short code | "HVAC" |
| `description` | ❌ | Detailed description | "Heating and cooling services" |
| `external_id` | ❌ | Your system's ID | "SYS-123" |
| `search_terms` | ❌ | Keywords for matching | `["heating", "AC"]` |
| `category` | ❌ | Grouping category | "Home Services" |

### Import Formats

#### CSV Format
```csv
name,code,description,external_id,search_terms,category
"HVAC Services","HVAC","Heating and cooling","HVAC-001","[""heating"",""cooling"",""AC""]","Home Services"
"Solar Energy","SOLAR","Solar panel installation","SOLAR-001","[""solar"",""photovoltaic""]","Energy"
```

#### JSON Format
```json
[
  {
    "name": "HVAC Services",
    "code": "HVAC",
    "description": "Heating and cooling",
    "externalId": "HVAC-001",
    "searchTerms": ["heating", "cooling", "AC"],
    "category": "Home Services"
  }
]
```

### Rebuilding Embeddings

After importing/updating industries, rebuild embeddings:

```bash
# All industries
rails embeddings:rebuild

# Specific project
rails embeddings:rebuild[5]

# Force rebuild (ignore existing)
rails embeddings:rebuild[5,true]
```

---

## Projects & Access Control

### Project Isolation

Each project has:
- ✅ Own set of industries
- ✅ Own API keys
- ✅ Own request logs
- ✅ Optional industry restrictions (if none, uses global industries)

### Creating Projects

**Admin UI:**
1. Projects → New Project
2. Fill in name, status
3. Optionally set `max_queue_size` for async limits

**Console:**
```ruby
project = Project.create!(
  name: "Client ABC",
  status: "active",
  max_queue_size: 100
)
```

### Project-Specific Industries

If a project has industries assigned, only those are searchable:

```ruby
project = Project.find(5)

# Link existing industries
project.industries << Industry.find([1, 2, 3])

# Or create project-specific
project.industries.create!(
  name: "Custom Service",
  code: "CUSTOM"
)
```

**If project has NO industries → searches ALL global industries**

---

## Examples

### Example 1: Simple Text Classification

```bash
curl -X POST https://api.example.com/api/v1/semantic_search \
  -H "X-Api-Key: sk_your_key" \
  -H "Content-Type: application/json" \
  -d '{
    "text": "I need someone to fix my leaking faucet"
  }'
```

### Example 2: Structured Form Data

```javascript
const response = await fetch('https://api.example.com/api/v1/semantic_search', {
  method: 'POST',
  headers: {
    'X-Api-Key': 'sk_your_key',
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    items: [
      {
        question: "What service do you need?",
        answer: "Bathroom renovation"
      },
      {
        question: "Additional details",
        answer: "Need new tiles and bathtub installation"
      }
    ]
  })
});

const data = await response.json();
console.log(data.results);
```

### Example 3: Async Batch Processing

```python
import requests
import time

# Submit batch
response = requests.post(
    'https://api.example.com/api/v1/semantic_search',
    headers={'X-Api-Key': 'sk_your_key'},
    json={
        'async': True,
        'items': [
            {'text': 'Solar panel installation'},
            {'text': 'Heating system repair'},
            {'text': 'Kitchen remodeling'},
            # ... 100 more items
        ]
    }
)

job_id = response.json()['job_id']
status_url = response.json()['status_url']

# Poll for completion
while True:
    status_response = requests.get(
        f'https://api.example.com{status_url}',
        headers={'X-Api-Key': 'sk_your_key'}
    )
    status_data = status_response.json()
    
    if status_data['status'] == 'completed':
        print('Results:', status_data['results'])
        break
    
    time.sleep(2)
```

### Example 4: Handling Multiple Sectors

```bash
# Input with multiple services mentioned
curl -X POST https://api.example.com/api/v1/semantic_search \
  -H "X-Api-Key: sk_your_key" \
  -H "Content-Type: application/json" \
  -d '{
    "text": "I need plumbing for new sink and electrical work for outlets"
  }'
```

Response will include multiple sectors detected:
```json
{
  "results": [
    {
      "sector_name": "Plumbing",
      "confidence": 0.92,
      "match": { "industry": { "name": "Plumbing Services" ... } }
    },
    {
      "sector_name": "Electrical",
      "confidence": 0.88,
      "match": { "industry": { "name": "Electrical Services" ... } }
    }
  ]
}
```

---

## Configuration

### Environment Variables

```bash
# Ollama Configuration
OLLAMA_API_URL=http://localhost:11434
OLLAMA_EMBEDDING_MODEL=nomic-embed-text

# Classification Thresholds
SEMANTIC_MIN_VECTOR_SCORE=0.82    # Minimum vector similarity (0-1)
SEMANTIC_MIN_TEXT_SCORE=0.6       # Minimum text match score (0-1)

# OpenAI (optional, for LLM classification)
OPENAI_API_KEY=sk_...
OPENAI_MODEL=gpt-4

# Database
DATABASE_URL=postgresql://user:pass@localhost/sector_classifier_production

# Redis (for Sidekiq)
REDIS_URL=redis://localhost:6379/0
```

### Tuning Classification

**Lower scores = More permissive (more matches, possibly less accurate)**
```bash
SEMANTIC_MIN_VECTOR_SCORE=0.70
SEMANTIC_MIN_TEXT_SCORE=0.5
```

**Higher scores = More strict (fewer matches, higher confidence)**
```bash
SEMANTIC_MIN_VECTOR_SCORE=0.90
SEMANTIC_MIN_TEXT_SCORE=0.7
```

### Elasticsearch (Optional)

For faster vector search on large datasets:

```bash
# Install and start Elasticsearch 8.x
# Configure in config/initializers/elasticsearch.rb

ELASTICSEARCH_URL=http://localhost:9200
```

Re-index after setup:
```ruby
Industry.__elasticsearch__.create_index! force: true
Industry.import
```

---

## Troubleshooting

### Issue: "No industries found"

**Cause:** No industries imported or linked to project.

**Solution:**
```ruby
project = Project.find_by(name: "Your Project")
puts project.industries.count  # Should be > 0
```

### Issue: "Embedding service returned nil"

**Cause:** Ollama not running or model not downloaded.

**Solution:**
```bash
# Check Ollama
curl http://localhost:11434/api/tags

# Pull model
ollama pull nomic-embed-text

# Restart Ollama
ollama serve
```

### Issue: Low accuracy / wrong matches

**Solutions:**
1. **Add search terms** to industries
   ```ruby
   industry.update!(search_terms: ["keyword1", "keyword2", "synonym"])
   ```

2. **Rebuild embeddings**
   ```bash
   rails embeddings:rebuild
   ```

3. **Adjust thresholds**
   ```bash
   SEMANTIC_MIN_VECTOR_SCORE=0.75  # Lower = more matches
   ```

4. **Check request logs**
   ```ruby
   RequestClassificationLog.last(10).each do |log|
     puts log.request_text
     puts log.pipeline_steps
   end
   ```

### Issue: "Queue full" (async mode)

**Cause:** Project queue limit reached.

**Solution:**
```ruby
project.update!(max_queue_size: 500)  # Increase limit
```

Or wait for jobs to process.

### Issue: API returns 401 Unauthorized

**Causes:**
- Invalid API key
- Expired API key
- Project disabled

**Solution:**
```ruby
api_key = ApiKey.find_by(token: "sk_...")
puts api_key.status        # Should be "active"
puts api_key.expires_at    # Should be nil or future date
puts api_key.project.status  # Should be "active"
```

---

## Admin UI

### 2FA Setup

All users are required to setup Two-Factor Authentication:

1. **First Login:**
   - After entering username/password
   - Redirected to 2FA setup page
   - Scan QR code with Google Authenticator / Authy
   - Enter 6-digit code to verify

2. **Subsequent Logins:**
   - Enter username/password
   - Enter 6-digit code from authenticator app
   - Access admin area

3. **Environment-Specific:**
   - Production: "Sector Classifier"
   - Staging: "Sector Classifier (Staging)"
   - Development: "Sector Classifier (Dev)"
   - Each environment has separate 2FA entry in your app

### Managing Users

```ruby
# Create admin user
user = User.create!(
  email: "admin@example.com",
  username: "admin",
  password: "secure_password",
  role: "admin"
)

# Users must setup 2FA on first login
# To disable 2FA (emergency only):
user.update!(otp_required_for_login: false)

# Re-enable 2FA enforcement:
user.update!(otp_required_for_login: true)
```

---

## API Reference Summary

| Endpoint | Method | Auth | Description |
|----------|--------|------|-------------|
| `/api/v1/semantic_search` | POST | API Key | Main classification endpoint |
| `/api/v1/classify` | POST | API Key | Legacy simple classification |
| `/api/v1/jobs/:job_id` | GET | API Key | Check async job status |

**Rate Limits:** None by default (configure in `config/initializers/rack_attack.rb`)

**Max Request Size:** 10MB (configurable in nginx/app server)

---

## Support & Resources

### Logs Location
- **Rails logs:** `log/production.log`
- **Sidekiq logs:** `log/sidekiq.log`
- **Classification logs:** Check `RequestClassificationLog` model in database

### Health Check
```bash
curl http://localhost:3000/health
# => { "status": "ok", "timestamp": "..." }
```

### Monitoring
```ruby
# Check recent classifications
RequestClassificationLog.where("created_at > ?", 1.hour.ago).count

# Average response time
RequestClassificationLog.average(:processing_time_ms)

# Success rate
total = RequestClassificationLog.count
ok = RequestClassificationLog.where(status: "ok").count
puts "Success rate: #{(ok.to_f / total * 100).round(2)}%"
```

---

## Next Steps

1. ✅ **Setup project and API keys**
2. ✅ **Import your industry list**
3. ✅ **Generate embeddings**
4. ✅ **Test API with sample requests**
5. ✅ **Integrate with your application**
6. ✅ **Monitor accuracy and tune thresholds**
7. ✅ **Scale as needed (add Sidekiq workers, Elasticsearch, etc.)**

---

**Questions or Issues?**
- Check the troubleshooting section
- Review request logs in the database
- Contact support team

**Version:** 1.0  
**Last Updated:** January 2026
