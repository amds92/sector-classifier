# Sector Classifier - Application Flow & Architecture

## Overview

This document explains the internal processing flow of the Sector Classifier system - from receiving a request to returning a classified result.

---

## Table of Contents

1. [High-Level Architecture](#high-level-architecture)
2. [Request Processing Flow](#request-processing-flow)
3. [Classification Pipeline](#classification-pipeline)
4. [Component Details](#component-details)
5. [Decision Trees](#decision-trees)
6. [Error Handling](#error-handling)
7. [Performance Optimization](#performance-optimization)

---

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         CLIENT APPLICATION                       │
│  (Your website, mobile app, CRM, ticketing system, etc.)       │
└──────────────────────────┬──────────────────────────────────────┘
                           │
                           │ HTTP POST /api/v1/semantic_search
                           │ Header: X-Api-Key: sk_abc123...
                           │ Body: { "text": "customer inquiry" }
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                      SECTOR CLASSIFIER API                       │
│                                                                  │
│  ┌────────────────┐  ┌──────────────┐  ┌───────────────┐      │
│  │  API Gateway   │→ │ Auth Layer   │→ │  Controller   │      │
│  │  (Rails)       │  │ (API Keys)   │  │  (Routing)    │      │
│  └────────────────┘  └──────────────┘  └───────┬───────┘      │
│                                                  │              │
│                                                  ▼              │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │           CLASSIFICATION PIPELINE ENGINE                  │  │
│  │                                                            │  │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌─────────┐ │  │
│  │  │   LLM    │→ │ Vector   │→ │  Text    │→ │ Validator│ │  │
│  │  │ Analyzer │  │ Search   │  │ Matcher  │  │  (QA)    │ │  │
│  │  └──────────┘  └──────────┘  └──────────┘  └─────────┘ │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                  │              │
│                                                  ▼              │
│  ┌────────────────┐  ┌──────────────┐  ┌───────────────┐      │
│  │   Database     │  │   Redis      │  │   Sidekiq     │      │
│  │  (PostgreSQL)  │  │   (Cache)    │  │   (Jobs)      │      │
│  └────────────────┘  └──────────────┘  └───────────────┘      │
└──────────────────────────┬──────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                    EXTERNAL AI SERVICES                          │
│                                                                  │
│  ┌────────────────┐              ┌──────────────────┐          │
│  │   Ollama       │              │  Elasticsearch   │          │
│  │  (Embeddings)  │              │  (Vector DB)     │          │
│  └────────────────┘              └──────────────────┘          │
└─────────────────────────────────────────────────────────────────┘
```

---

## Request Processing Flow

### Step-by-Step Journey of a Request

```
1. CLIENT SENDS REQUEST
   ↓
   POST /api/v1/semantic_search
   Headers: { "X-Api-Key": "sk_abc123..." }
   Body: { "text": "I need solar panel installation" }

2. RAILS ROUTER
   ↓
   Routes to: Api::V1::SemanticSearchController#create
   
3. API AUTHENTICATION
   ↓
   ┌─ Check API Key in header
   ├─ Validate key is active and not expired
   ├─ Load associated Project
   ├─ Check project status (active/disabled)
   └─ Update api_key.last_used_at timestamp
   
   ✅ Success → Continue to Step 4
   ❌ Failure → Return 401 Unauthorized

4. ASYNC vs SYNC DECISION
   ↓
   params[:async] == true?
   
   YES → ASYNC PATH (Step 5A)
   NO  → SYNC PATH (Step 5B)

5A. ASYNC PATH
   ↓
   ├─ Create ClassificationRequest record (status: queued)
   ├─ Check project queue capacity
   ├─ Enqueue job via ProjectQueueManager
   └─ Return 202 Accepted with job_id
   
   Later: Sidekiq worker processes job → Same as SYNC PATH

5B. SYNC PATH (Main Flow)
   ↓
   Continue to Step 6...

6. TEXT PREPROCESSING
   ↓
   ├─ Extract all text from request (questions + answers)
   ├─ Combine fragments: "question | answer | additional_info"
   └─ Clean and normalize text

7. LLM CLASSIFICATION (LeadClassifier)
   ↓
   ┌─ Send text to LLM (GPT-4/Ollama)
   ├─ Prompt: "Extract industry sectors from this text"
   ├─ LLM returns structured data:
   │  [
   │    {
   │      sector_name: "Solar Energy",
   │      intent: "solar panel installation",
   │      confidence: 0.95
   │    }
   │  ]
   └─ Log raw LLM response

8. CREATE REQUEST LOG
   ↓
   RequestClassificationLog.create!(
     request_text: "...",
     raw_response_json: { llm_output },
     status: "ok"
   )

9. FOR EACH SECTOR DETECTED
   ↓
   Loop through sectors from LLM...
   
   9A. DIRECT TEXT MATCH (Fastest)
       ↓
       ├─ Check if sector_name matches industry.name (exact)
       ├─ Check if sector_name matches industry.code
       ├─ Check if sector_name matches industry.external_id
       ├─ Check if sector_name in industry.search_terms
       └─ Match found? → Score: 1.0, Skip to Step 12
       
       No match → Continue to 9B
   
   9B. VECTOR EMBEDDING SEARCH
       ↓
       ├─ Generate embedding for "sector_name - intent"
       │  └─ Call Ollama API: embed(text)
       │     Returns: [0.123, -0.456, 0.789, ...] (384 dimensions)
       │
       ├─ Search Elasticsearch (if available)
       │  └─ KNN search on IndustryEmbedding.embedding field
       │     Returns: Top 3 matches with _score
       │
       ├─ Fallback: In-memory cosine similarity
       │  └─ Calculate cosine(query_vec, industry_vec) for all
       │     Returns: Best match with score
       │
       └─ Score > MIN_VECTOR_SCORE (0.82)?
          YES → Keep match, Continue to Step 12
          NO  → Continue to 9C
   
   9C. TEXT CLASSIFIER (Fallback)
       ↓
       ├─ Use SimpleClassifier (keyword-based)
       ├─ Match sector text against industry names/terms
       ├─ Calculate text similarity score
       └─ Score > MIN_TEXT_SCORE (0.6)?
          YES → Keep match
          NO  → No match found (empty result)

10. MATCH VALIDATION
    ↓
    For each match found, validate with MatchValidator:
    
    ├─ LLM-based validation:
    │  "Does industry '{industry.name}' match request '{sector_name}'?"
    │  
    ├─ LLM returns:
    │  { valid: true/false, reason: "...", suggestions: [...] }
    │  
    └─ If invalid:
       ├─ Try suggestions from validator
       ├─ Re-run text search with suggestions
       └─ Keep original match if no better alternative

11. RETRY LOGIC (if validation failed)
    ↓
    ├─ Try sector_name without intent
    ├─ Try validator suggestions
    └─ Search again with modified queries

12. BUILD RESPONSE
    ↓
    For each sector:
    {
      sector_name: "Solar Energy",
      intent: "solar panel installation",
      confidence: 0.95,  // from LLM
      match: {
        industry: {
          id: 42,
          name: "Solar Installation Services",
          code: "SOLAR",
          description: "...",
          external_id: "SOL-001",
          category: "Energy"
        },
        score: 0.92  // from vector/text search
      }
    }

13. UPDATE LOGS
    ↓
    ├─ Update RequestClassificationLog.response_payload
    ├─ Store pipeline_steps (which method found the match)
    └─ Store validator_logs (validation results)

14. RETURN RESPONSE
    ↓
    HTTP 200 OK
    {
      "results": [
        { sector_name, intent, confidence, match },
        { sector_name, intent, confidence, match },
        ...
      ]
    }

15. CLIENT RECEIVES RESULT
    ↓
    Your application uses the industry data to:
    - Route to correct team
    - Trigger workflows
    - Update CRM
    - Generate quote
    - etc.
```

---

## Classification Pipeline

### The Multi-Stage Matching Strategy

```
┌─────────────────────────────────────────────────────────────────┐
│                     INPUT: Customer Text                         │
│  "I need bathroom renovation with new tiles and fixtures"       │
└────────────────────────┬─────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│                  STAGE 1: LLM EXTRACTION                         │
│                                                                  │
│  LLM (GPT-4) analyzes text and extracts:                        │
│  ┌────────────────────────────────────────────────────┐         │
│  │ Sector: "Bathroom Renovation"                       │         │
│  │ Intent: "renovation with tiles and fixtures"        │         │
│  │ Confidence: 0.92                                    │         │
│  └────────────────────────────────────────────────────┘         │
└────────────────────────┬─────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│              STAGE 2: DIRECT MATCH (Fastest)                     │
│                                                                  │
│  Check exact matches:                                            │
│  ├─ Industry.name == "Bathroom Renovation"? ❌                  │
│  ├─ Industry.code == "BATHROOM RENOVATION"? ❌                  │
│  ├─ Industry.search_terms contains "bathroom renovation"? ❌    │
│  └─ No direct match found                                       │
│                                                                  │
│  → Continue to Stage 3                                           │
└────────────────────────┬─────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│            STAGE 3: VECTOR EMBEDDING SEARCH                      │
│                                                                  │
│  Step 1: Generate Embedding                                      │
│  ┌────────────────────────────────────────────────────┐         │
│  │ Text: "Bathroom Renovation - renovation with..."   │         │
│  │ Ollama API → [0.23, -0.45, 0.67, ..., 0.12]       │         │
│  │ (384-dimensional vector)                            │         │
│  └────────────────────────────────────────────────────┘         │
│                                                                  │
│  Step 2: Search Similar Vectors                                  │
│  ┌────────────────────────────────────────────────────┐         │
│  │ Elasticsearch KNN Search:                           │         │
│  │ ┌─────────────────────────────────────────┐        │         │
│  │ │ Match 1: "Bathroom Remodeling"          │        │         │
│  │ │ Score: 0.94 ✅ (> 0.82 threshold)       │        │         │
│  │ │ Industry ID: 15                          │        │         │
│  │ ┌─────────────────────────────────────────┐        │         │
│  │ │ Match 2: "Home Renovation"              │        │         │
│  │ │ Score: 0.78 ❌ (< 0.82 threshold)       │        │         │
│  │ └─────────────────────────────────────────┘        │         │
│  └────────────────────────────────────────────────────┘         │
│                                                                  │
│  ✅ Best Match: Industry #15 "Bathroom Remodeling" (0.94)      │
│                                                                  │
│  → Continue to Stage 4 for validation                            │
└────────────────────────┬─────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│         STAGE 4: VALIDATION (Quality Check)                      │
│                                                                  │
│  MatchValidator checks if match makes sense:                     │
│  ┌────────────────────────────────────────────────────┐         │
│  │ LLM Prompt:                                         │         │
│  │ "Does 'Bathroom Remodeling' match a request for    │         │
│  │  'bathroom renovation with tiles and fixtures'?"    │         │
│  │                                                     │         │
│  │ LLM Response:                                       │         │
│  │ {                                                   │         │
│  │   valid: true,                                      │         │
│  │   reason: "Perfect match - both refer to bathroom   │         │
│  │            improvement work",                       │         │
│  │   suggestions: []                                   │         │
│  │ }                                                   │         │
│  └────────────────────────────────────────────────────┘         │
│                                                                  │
│  ✅ Validation passed → Keep match                              │
└────────────────────────┬─────────────────────────────────────────┘
                         │
                         ▼
┌─────────────────────────────────────────────────────────────────┐
│                    FINAL RESULT                                  │
│                                                                  │
│  {                                                               │
│    sector_name: "Bathroom Renovation",                          │
│    intent: "renovation with tiles and fixtures",                │
│    confidence: 0.92,  // From LLM extraction                    │
│    match: {                                                      │
│      industry: {                                                 │
│        id: 15,                                                   │
│        name: "Bathroom Remodeling",                             │
│        code: "BATH-REM",                                         │
│        category: "Home Improvement"                             │
│      },                                                          │
│      score: 0.94  // From vector search                         │
│    }                                                             │
│  }                                                               │
└─────────────────────────────────────────────────────────────────┘
```

### Alternative Path: Text Classifier Fallback

If vector search fails (score too low or no embeddings):

```
┌─────────────────────────────────────────────────────────────────┐
│            FALLBACK: TEXT CLASSIFIER                             │
│                                                                  │
│  SimpleClassifier (keyword-based matching):                      │
│  ┌────────────────────────────────────────────────────┐         │
│  │ Input: "Bathroom Renovation"                        │         │
│  │                                                     │         │
│  │ Compare against all industries:                     │         │
│  │ - Split into tokens: ["bathroom", "renovation"]     │         │
│  │ - Check each industry's:                            │         │
│  │   • name                                            │         │
│  │   • search_terms                                    │         │
│  │   • description                                     │         │
│  │                                                     │         │
│  │ Scoring:                                            │         │
│  │ - Exact word match: +10 points                      │         │
│  │ - Partial match: +5 points                          │         │
│  │ - Similar word: +3 points                           │         │
│  │                                                     │         │
│  │ Best Match:                                         │         │
│  │ "Bathroom Remodeling" - 18 points                  │         │
│  │ Normalized score: 0.72 (18/25)                     │         │
│  └────────────────────────────────────────────────────┘         │
│                                                                  │
│  Score > 0.6? ✅ → Use this match                               │
└─────────────────────────────────────────────────────────────────┘
```

---

## Component Details

### 1. API Authentication Layer

```ruby
# app/controllers/api/v1/base_controller.rb

def authenticate_api_key!
  # 1. Extract API key from request
  token = request.headers["X-Api-Key"] || params[:api_key]
  
  # 2. Validate token exists
  return error_401("missing API key") if token.blank?
  
  # 3. Find API key in database
  @current_api_key = ApiKey.active.find_by(token: token)
  return error_401("invalid API key") if @current_api_key.nil?
  
  # 4. Check expiration
  return error_401("expired API key") if @current_api_key.expired?
  
  # 5. Load associated project
  @current_project = @current_api_key.project
  return error_401("project disabled") if @current_project.disabled?
  
  # 6. Update last used timestamp
  @current_api_key.update_column(:last_used_at, Time.current)
  
  # ✅ Authentication successful
end
```

**Flow:**
1. Request arrives with `X-Api-Key: sk_abc123...`
2. Check if key exists and is active
3. Check if not expired
4. Load project and verify it's active
5. Record usage timestamp
6. Allow request to continue

### 2. LLM Classifier (LeadClassifier)

```ruby
# app/services/lead_classifier.rb

def classify(text)
  # 1. Build LLM prompt
  prompt = <<~PROMPT
    Extract business sectors from this customer inquiry.
    Return JSON array with: sector_name, intent, confidence
    
    Text: #{text}
  PROMPT
  
  # 2. Call LLM API (OpenAI/Ollama)
  response = llm_client.chat(prompt)
  
  # 3. Parse JSON response
  sectors = JSON.parse(response)
  # => [
  #      { sector_name: "HVAC", intent: "heating repair", confidence: 0.9 },
  #      { sector_name: "Plumbing", intent: "pipe leak", confidence: 0.8 }
  #    ]
  
  # 4. Return structured data
  {
    sectors: sectors,
    raw: response  # For logging
  }
end
```

**Why LLM First?**
- Understands context and intent
- Handles typos and informal language
- Can detect multiple sectors in one request
- Provides confidence scores

### 3. Vector Embedding Generation

```ruby
# lib/clients/ollama_client.rb

def embed(text)
  # 1. Send request to Ollama
  response = HTTP.post(
    "#{OLLAMA_URL}/api/embeddings",
    json: {
      model: "nomic-embed-text",
      prompt: text
    }
  )
  
  # 2. Extract embedding vector
  embedding = response.parse["embedding"]
  # => [0.234, -0.456, 0.789, ..., 0.123]  (384 dimensions)
  
  # 3. Return vector
  embedding
end
```

**Vector Properties:**
- 384 dimensions (for nomic-embed-text model)
- Each dimension is a float between -1 and 1
- Semantically similar texts have similar vectors
- Used for cosine similarity comparison

### 4. Elasticsearch Vector Search

```ruby
# Search using KNN (K-Nearest Neighbors)

IndustryEmbedding.__elasticsearch__.client.search(
  index: "industry_embeddings",
  body: {
    knn: {
      field: "embedding",
      query_vector: [0.23, -0.45, ...],  # 384 dimensions
      k: 3,  # Return top 3 matches
      num_candidates: 50  # Check 50 candidates
    },
    _source: ["industry_id", "industry_name", "category"],
    size: 3
  }
)

# Returns:
{
  "hits": {
    "hits": [
      {
        "_score": 0.94,  # Similarity score
        "_source": {
          "industry_id": 15,
          "industry_name": "Bathroom Remodeling"
        }
      },
      ...
    ]
  }
}
```

**Why Elasticsearch?**
- Fast vector search (milliseconds)
- Scales to millions of vectors
- Built-in similarity algorithms
- Handles high request volume

### 5. Cosine Similarity (Fallback)

```ruby
def cosine(vector_a, vector_b)
  # 1. Calculate dot product
  dot_product = vector_a.zip(vector_b).sum { |a, b| a * b }
  
  # 2. Calculate magnitudes
  magnitude_a = Math.sqrt(vector_a.sum { |x| x**2 })
  magnitude_b = Math.sqrt(vector_b.sum { |x| x**2 })
  
  # 3. Calculate cosine similarity
  similarity = dot_product / (magnitude_a * magnitude_b)
  # => 0.94 (value between -1 and 1, higher = more similar)
  
  similarity
end
```

**Use Case:**
- When Elasticsearch is not available
- Small datasets (< 1000 industries)
- Development/testing environments

### 6. Match Validator (Quality Assurance)

```ruby
# app/services/match_validator.rb

def validate(sector_name:, industry:, request_text:, score:)
  # 1. Build validation prompt
  prompt = <<~PROMPT
    Does the industry "#{industry.name}" (#{industry.description}) 
    match a customer request for "#{sector_name}"?
    
    Original request: #{request_text}
    
    Return JSON: { valid: true/false, reason: "...", suggestions: [...] }
  PROMPT
  
  # 2. Ask LLM
  response = llm_client.chat(prompt)
  result = JSON.parse(response)
  
  # 3. Return validation result
  {
    valid: result["valid"],
    reason: result["reason"],
    suggestions: result["suggestions"]
  }
  
  # Example response:
  # {
  #   valid: false,
  #   reason: "Industry is about HVAC, request is about plumbing",
  #   suggestions: ["Plumbing Services", "Pipe Repair"]
  # }
end
```

**Purpose:**
- Catch false positives from vector search
- Ensure semantic relevance
- Provide better alternatives if match is wrong

---

## Decision Trees

### Main Classification Decision Tree

```
START: Receive sector from LLM
  │
  ├─► Has sector_name?
  │   ├─ YES → Continue
  │   └─ NO  → Return empty match
  │
  ├─► Try Direct Text Match
  │   └─► Match found?
  │       ├─ YES → Score: 1.0, DONE ✅
  │       └─ NO  → Continue
  │
  ├─► Generate Embedding
  │   └─► Embedding successful?
  │       ├─ YES → Try Vector Search
  │       │   └─► Match score > 0.82?
  │       │       ├─ YES → Keep match, Continue to Validation
  │       │       └─ NO  → Try Text Classifier
  │       └─ NO  → Try Text Classifier
  │
  ├─► Text Classifier
  │   └─► Match score > 0.6?
  │       ├─ YES → Keep match
  │       └─ NO  → Return empty match
  │
  ├─► Validate Match
  │   └─► Validation passed?
  │       ├─ YES → Return match ✅
  │       └─ NO  → Retry with suggestions → Return best match
  │
  └─► DONE
```

### Async vs Sync Decision

```
Request arrives
  │
  └─► params[:async] == true?
      │
      ├─ YES → Async Path
      │   │
      │   ├─► Check queue capacity
      │   │   └─► Queue full?
      │   │       ├─ YES → Return 503 Service Unavailable
      │   │       └─ NO  → Continue
      │   │
      │   ├─► Create ClassificationRequest record
      │   ├─► Enqueue Sidekiq job
      │   └─► Return 202 Accepted { job_id, status_url }
      │
      └─ NO  → Sync Path
          │
          └─► Process immediately
              └─► Return 200 OK { results }
```

---

## Error Handling

### Error Response Hierarchy

```
┌─────────────────────────────────────────────────────────┐
│                  REQUEST ARRIVES                         │
└────────────────────────┬────────────────────────────────┘
                         │
                         ▼
                 ┌───────────────┐
                 │ Authentication│
                 └───────┬───────┘
                         │
        ┌────────────────┼────────────────┐
        │                │                │
        ▼                ▼                ▼
   ❌ No Key      ❌ Invalid Key   ❌ Expired Key
   401 Unauthorized  401 Unauthorized  401 Unauthorized
        │
        ▼
   ┌─────────────────┐
   │ Project Check   │
   └────────┬────────┘
            │
            ▼
       ❌ Disabled
       401 Unauthorized
            │
            ▼
   ┌─────────────────┐
   │ Queue Check     │ (if async)
   └────────┬────────┘
            │
            ▼
       ❌ Queue Full
       503 Service Unavailable
            │
            ▼
   ┌─────────────────┐
   │ Classification  │
   └────────┬────────┘
            │
     ┌──────┴──────┐
     │             │
     ▼             ▼
 ✅ Success    ⚠️ Partial Success
 200 OK         200 OK
 { results }    { results: [...],
                  warnings: [...] }
```

### Error Response Examples

**1. Missing API Key**
```json
HTTP 401 Unauthorized
{
  "error": "missing API key"
}
```

**2. Invalid API Key**
```json
HTTP 401 Unauthorized
{
  "error": "invalid API key"
}
```

**3. Queue Full (Async)**
```json
HTTP 503 Service Unavailable
{
  "error": "Queue full",
  "message": "Project queue is full (max: 100)",
  "max_queue_size": 100
}
```

**4. No Matches Found (Partial Success)**
```json
HTTP 200 OK
{
  "results": [
    {
      "sector_name": "Unknown Service",
      "intent": "unclear request",
      "confidence": 0.3,
      "match": null
    }
  ]
}
```

**5. LLM/Embedding Service Error**
```
Internal handling:
- Log error
- Fall back to text classifier
- Return partial results if possible
- If total failure: Return 200 with empty results
```

---

## Performance Optimization

### Caching Strategy

```
┌──────────────────────────────────────────────────────────┐
│                    CACHE LAYERS                           │
└──────────────────────────────────────────────────────────┘

1. API KEY CACHE (Redis)
   ├─ Key: "api_key:#{token}"
   ├─ Value: { project_id, status, expires_at }
   ├─ TTL: 5 minutes
   └─ Reduces database lookups

2. PROJECT DATA CACHE
   ├─ Key: "project:#{id}:industries"
   ├─ Value: Array of industry IDs
   ├─ TTL: 15 minutes
   └─ Avoids repeated queries

3. EMBEDDING CACHE
   ├─ Key: "embedding:#{text_hash}"
   ├─ Value: [0.23, -0.45, ...] (vector)
   ├─ TTL: 1 hour
   └─ Reuse embeddings for identical text

4. ELASTICSEARCH INDEX CACHE
   ├─ ES handles internal caching
   └─ Near-instant vector lookups
```

### Request Batching

```
Single request:
POST { "text": "..." }
Time: ~800ms

Batch request:
POST { "items": [
  { "text": "..." },
  { "text": "..." },
  { "text": "..." }
]}
Time: ~1200ms (400ms per item vs 800ms)

Efficiency: 66% faster per item
```

### Database Optimization

```
┌──────────────────────────────────────────────────────────┐
│                    KEY INDEXES                            │
└──────────────────────────────────────────────────────────┘

1. api_keys
   ├─ index on: token (unique)
   ├─ index on: status
   └─ index on: [project_id, status]

2. industries
   ├─ index on: [project_id, name]
   ├─ index on: code
   ├─ index on: external_id
   └─ GIN index on: search_terms (JSONB)

3. industry_embeddings
   ├─ index on: industry_id
   └─ Elasticsearch handles vector index

4. classification_requests
   ├─ index on: [project_id, created_at]
   ├─ index on: job_id (unique)
   └─ index on: [api_key_id, status]
```

---

## System Health Monitoring

### Key Metrics to Track

```
┌──────────────────────────────────────────────────────────┐
│                  PERFORMANCE METRICS                      │
└──────────────────────────────────────────────────────────┘

1. RESPONSE TIME
   ├─ Target: < 1 second (p95)
   ├─ Measure: Time from request to response
   └─ Alert: If > 2 seconds for 5 minutes

2. ACCURACY RATE
   ├─ Target: > 90%
   ├─ Measure: Manual validation sample
   └─ Alert: If drops below 85%

3. THROUGHPUT
   ├─ Target: 100+ requests/second
   ├─ Measure: Requests processed per second
   └─ Alert: If queue backlog grows

4. ERROR RATE
   ├─ Target: < 1%
   ├─ Measure: 5xx errors / total requests
   └─ Alert: If > 5%

5. CACHE HIT RATE
   ├─ Target: > 70%
   ├─ Measure: Cache hits / total lookups
   └─ Optimize: If < 50%
```

### Bottleneck Identification

```
Common Bottlenecks:

1. LLM Response Time
   Problem: LLM takes 2-5 seconds
   Solution: Use faster models or increase timeout

2. Embedding Generation
   Problem: Ollama slow on cold start
   Solution: Keep Ollama warm with health checks

3. Database Queries
   Problem: Slow industry lookups
   Solution: Add indexes, use caching

4. Elasticsearch
   Problem: Index outdated
   Solution: Rebuild embeddings regularly

5. Queue Overflow
   Problem: Too many async jobs
   Solution: Increase workers or queue size
```

---

## Summary

### Request Flow Summary

1. **Authentication** → Validate API key and project
2. **Route Decision** → Sync or Async processing
3. **LLM Analysis** → Extract sectors from text
4. **Multi-Stage Matching** → Direct → Vector → Text
5. **Validation** → QA check with LLM
6. **Response** → Return matched industries
7. **Logging** → Store for analytics

### Key Takeaways

- ✅ **Multi-layered approach** ensures high accuracy
- ✅ **Fallback mechanisms** handle edge cases
- ✅ **Validation step** reduces false positives
- ✅ **Caching & optimization** for speed
- ✅ **Comprehensive logging** for debugging
- ✅ **Error handling** for reliability

---

**Questions?**
- Technical: See [TECHNICAL_GUIDE.md](TECHNICAL_GUIDE.md)
- Business: See [GUIDE.md](GUIDE.md)

*Last Updated: January 2026*
