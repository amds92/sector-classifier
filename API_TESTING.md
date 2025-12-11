# API Testing Guide

Complete guide for testing the Semantic Search API endpoint.

## Quick Start

### 1. Get Your API Key

First, create an API key in the admin panel:
```
http://localhost:3000/admin/projects/{project_id}
```

Click "Create Key" and copy the token.

### 2. Run Basic Test

```bash
curl -X POST "http://localhost:3000/api/v1/semantic_search" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_API_KEY" \
  -d '{
    "items": [
      {
        "question": "Neue Fenster und Türen einbauen",
        "answers": ["Holzfenster, 5 Stück, Altbau"]
      }
    ]
  }'
```

## Test Suites

### Option 1: Bash Script (Simple)

```bash
# 1. Edit the API key in test_api.sh
vim test_api.sh

# 2. Make executable
chmod +x test_api.sh

# 3. Run tests
./test_api.sh
```

### Option 2: Python Script (Advanced)

Requires: Python 3.7+ and `requests` library

```bash
# 1. Install dependencies
pip3 install requests

# 2. Edit the API key in test_api.py
vim test_api.py

# 3. Run tests
python3 test_api.py
```

## API Endpoint

**URL:** `POST /api/v1/semantic_search`

**Headers:**
- `Content-Type: application/json`
- `X-API-Key: your-api-key-here`

**Request Body:**
```json
{
  "items": [
    {
      "question": "Service request description",
      "answers": ["Additional details", "More context"]
    }
  ]
}
```

**Response (200 OK):**
```json
{
  "results": [
    {
      "sector_name": "Classified sector name",
      "intent": "Extracted intent",
      "confidence": 0.95,
      "match": {
        "score": 0.98,
        "industry": {
          "id": 123,
          "code": "4457",
          "name": "Industry Name",
          "category": "Category",
          "description": "Description"
        }
      }
    }
  ]
}
```

## Test Scenarios

### 1. Construction & Renovation

#### Window Installation
```json
{
  "items": [{
    "question": "Neue Fenster und Türen einbauen",
    "answers": ["Holzfenster, 5 Stück, Altbau"]
  }]
}
```

**Expected:** Match "Fenster" (Windows) industry

#### Interior Painting
```json
{
  "items": [{
    "question": "Wohnung innen streichen lassen",
    "answers": ["Ca. 120qm, Wohnzimmer und Küche"]
  }]
}
```

**Expected:** Match "Malerarbeiten" (Painting) industry

### 2. Transportation

#### Car Rental
```json
{
  "items": [{
    "question": "Ich brauche ein Auto für 3 Tage in Berlin",
    "answers": ["Abholung morgen, Rückgabe am Freitag"]
  }]
}
```

**Expected:** Match "Autovermietung" (Car Rental) industry

### 3. Home Services

#### Garden Landscaping
```json
{
  "items": [{
    "question": "Garten anlegen",
    "answers": ["Rasen säen, Bäume pflanzen"]
  }]
}
```

**Expected:** Match "Gartenbau" (Landscaping) industry

#### Heating Repair
```json
{
  "items": [{
    "question": "Heizung reparieren",
    "answers": ["Gasheizung macht komische Geräusche"]
  }]
}
```

**Expected:** Match "Heizung" (Heating) industry

### 4. Batch Requests

Test multiple items in one request:
```json
{
  "items": [
    {
      "question": "Küche renovieren",
      "answers": ["Neue Fliesen und Elektroarbeiten"]
    },
    {
      "question": "Garten anlegen",
      "answers": ["Rasen säen, Bäume pflanzen"]
    },
    {
      "question": "Heizung reparieren",
      "answers": ["Gasheizung macht komische Geräusche"]
    }
  ]
}
```

**Expected:** 3 results with appropriate matches

### 5. Edge Cases

#### Ambiguous Request
```json
{
  "items": [{
    "question": "Ich brauche Hilfe",
    "answers": ["Schnell bitte"]
  }]
}
```

**Expected:** Low confidence or no match

#### Empty Answers
```json
{
  "items": [{
    "question": "Umzug organisieren",
    "answers": []
  }]
}
```

**Expected:** Match based only on question

#### Minimal Information
```json
{
  "items": [{
    "question": "Maler",
    "answers": ["Berlin"]
  }]
}
```

**Expected:** Match "Malerarbeiten"

## Score Interpretation

- **score >= 0.85:** High confidence - Direct match
- **score 0.70-0.84:** Medium confidence - Good semantic match
- **score 0.60-0.69:** Low confidence - Weak match (threshold)
- **score < 0.60:** Rejected - Below threshold

## Validation System

The API includes an AI-powered MatchValidator that:

1. **Validates** if the matched industry fits the request
2. **Provides reasoning** for the decision
3. **Suggests alternatives** if the match is invalid
4. **Retries** with suggestions if needed

Check the `validator_logs` in admin for details.

## Environment Variables

Configure thresholds in `.env`:

```bash
# Minimum score for vector search (Elasticsearch embeddings)
SEMANTIC_MIN_VECTOR_SCORE=0.82

# Minimum score for text search (fallback textual classifier)
SEMANTIC_MIN_TEXT_SCORE=0.6
```

## Monitoring

View detailed logs in the admin panel:
```
http://localhost:3000/admin/classification_requests
```

Each request shows:
- **Final Response:** Complete API response
- **Validator Logs:** AI validation decisions and reasoning
- **Pipeline Steps:** Processing steps and intermediate results

## Performance Tips

1. **Batch requests** when possible (up to 10 items recommended)
2. **Provide context** in answers array for better accuracy
3. **Monitor scores** to adjust thresholds if needed
4. **Check validator logs** to understand matching decisions

## Error Codes

- **401 Unauthorized:** Missing or invalid API key
- **422 Unprocessable Entity:** Invalid request format
- **500 Internal Server Error:** Server error (check logs)

## Support

For issues or questions:
1. Check the admin logs at `/admin/classification_requests`
2. Verify API key is valid and active
3. Ensure industries are loaded for your project
4. Check Ollama service is running (`ollama list`)
