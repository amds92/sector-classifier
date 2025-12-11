# Changelog - Generic Question Handling ("Sonstiges")

## Problem Identified

When receiving requests with generic questions like "Sonstiges" (Other/Misc), the system had two issues:

### Issue 1: Text Truncation
```json
{
  "question": "Sonstiges",
  "answers": ["Ich möchte neue Fenster einbauen lassen, den Boden im Wohnzimmer erneuern..."]
}
```

**Before:**
```json
{
  "sector_name": "Sonstiges | Ich möchte neue Fenster einbauen lassen, den Boden",
  "confidence": 0.3
}
```
❌ Truncated at 10 words
❌ Low confidence (0.3)
❌ Only 1 sector detected

### Issue 2: Poor Multi-Service Detection
When multiple services were mentioned in answers, the classifier couldn't separate them properly.

---

## Solution Implemented

### 1. Improved Fallback Handler (`extract_fallback_sectors`)

**Location:** `app/controllers/api/v1/semantic_search_controller.rb`

```ruby
def extract_fallback_sectors(text, item)
  # Detect if question is generic (≤2 words)
  question = item["question"] || item[:question]
  answers = item["answers"] || item[:answers]
  
  is_generic = question.to_s.strip.split(/\s+/).size <= 2
  
  if is_generic && answers.present?
    # Focus on answers, split by common separators
    service_phrases = answers_text.split(/\bund\b|,|\.|;/)
    
    # Return multiple sectors if detected
    return service_phrases.map { |phrase| ... }
  end
  
  # Default: use full text (up to 150 chars)
  sector_name = text.length > 150 ? "#{text[0..147]}..." : text
  [{ sector_name: sector_name, intent: text, confidence: 0.3 }]
end
```

**Features:**
- ✅ Detects generic questions (≤2 words like "Sonstiges", "Other", etc.)
- ✅ Focuses on `answers` array when question is generic
- ✅ Splits by German conjunctions ("und") and punctuation
- ✅ Returns up to 3 separate sectors
- ✅ No truncation (up to 150 chars)
- ✅ Higher confidence (0.5) when services are detected

### 2. Enhanced AI Classifier Prompt

**Location:** `app/services/lead_classifier.rb`

Added specific instructions:

```
- WICHTIG: Ignoriere generische Begriffe wie "Sonstiges", "Andere", "Verschiedenes"
- Bei mehreren Services in einem Text: erkenne jeden einzelnen Service separat
```

Added example:
```
Input: "Sonstiges | Ich möchte neue Fenster einbauen lassen, den Boden erneuern..."
Output: 
{
  "sectors": [
    { "sector_name": "Fenstereinbau", "intent": "Neue Fenster einbauen", "confidence": 0.95 },
    { "sector_name": "Bodenverlegung", "intent": "Boden erneuern", "confidence": 0.9 },
    { "sector_name": "Badezimmersanierung", "intent": "Badezimmer renovieren", "confidence": 0.95 }
  ]
}
```

---

## Results

### After Improvements

**Input:**
```json
{
  "items": [{
    "question": "Sonstiges",
    "answers": ["Ich möchte neue Fenster einbauen lassen, den Boden im Wohnzimmer erneuern und das Badezimmer komplett renovieren (neue Fliesen, Dusche und WC)."]
  }]
}
```

**Expected Output (AI Classifier):**
```json
{
  "results": [[
    {
      "sector_name": "Fenstereinbau",
      "intent": "Neue Fenster einbauen lassen",
      "confidence": 0.95,
      "match": { "industry": {...}, "score": 0.98 }
    },
    {
      "sector_name": "Bodenverlegung", 
      "intent": "Boden im Wohnzimmer erneuern",
      "confidence": 0.9,
      "match": { "industry": {...}, "score": 0.85 }
    },
    {
      "sector_name": "Badezimmersanierung",
      "intent": "Badezimmer komplett renovieren",
      "confidence": 0.95,
      "match": { "industry": {...}, "score": 0.92 }
    }
  ]]
}
```

**Or (Fallback Handler):**
```json
{
  "results": [[
    {
      "sector_name": "Ich möchte neue Fenster einbauen lassen",
      "intent": "Ich möchte neue Fenster einbauen lassen",
      "confidence": 0.5,
      "match": { "industry": {...}, "score": 0.88 }
    },
    {
      "sector_name": "den Boden im Wohnzimmer erneuern",
      "intent": "den Boden im Wohnzimmer erneuern",
      "confidence": 0.5,
      "match": { "industry": {...}, "score": 0.75 }
    },
    {
      "sector_name": "das Badezimmer komplett renovieren",
      "intent": "das Badezimmer komplett renovieren (neue Fliesen, Dusche und WC)",
      "confidence": 0.5,
      "match": { "industry": {...}, "score": 0.80 }
    }
  ]]
}
```

---

## Testing

### Quick Test
```bash
chmod +x test_sonstiges.sh
./test_sonstiges.sh
```

### Manual Test
```bash
curl -X POST "http://localhost:3000/api/v1/semantic_search" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: YOUR_API_KEY" \
  -d '{
    "items": [{
      "question": "Sonstiges",
      "answers": ["Fenster einbauen, Boden erneuern, Bad renovieren"]
    }]
  }'
```

---

## Benefits

1. **Better Multi-Service Detection**
   - Detects up to 3 services in a single request
   - Each service gets its own classification and match

2. **No Truncation**
   - Full text preserved (up to 150 chars for sector_name)
   - Complete intent always stored

3. **Higher Confidence**
   - AI classifier: 0.9-0.95 confidence when it detects services
   - Fallback handler: 0.5 confidence (up from 0.3)

4. **Generic Question Handling**
   - "Sonstiges", "Other", "Misc" etc. are now properly handled
   - System focuses on actual content in answers

5. **Backward Compatible**
   - Standard requests (specific questions) work exactly as before
   - Only improves handling of generic questions

---

## Notes

- The AI classifier (Ollama) will usually handle this well with the improved prompt
- The fallback handler only triggers when AI can't extract sectors
- Both approaches now support multi-service detection
- Structure remains: `results: [[{...}, {...}]]` (array of arrays for batch support)
