#!/bin/bash

# Test "Sonstiges" (generic question) handling
# This tests the improved classifier with generic questions

API_URL="http://localhost:3000/api/v1/semantic_search"
API_KEY="your-api-key-here"  # Replace with actual API key

echo "=========================================="
echo "Testing 'Sonstiges' (Generic Question)"
echo "=========================================="
echo ""

# Test 1: Sonstiges with multiple services
echo "Test 1: Multiple Services in Answers"
echo "-------------------------------------------"
echo "Input: Generic question 'Sonstiges' with detailed answers"
echo ""

curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Sonstiges",
        "answers": [
          "Ich möchte neue Fenster einbauen lassen, den Boden im Wohnzimmer erneuern und das Badezimmer komplett renovieren (neue Fliesen, Dusche und WC)."
        ]
      }
    ]
  }' | jq '.'

echo ""
echo ""

# Test 2: Comparison - Standard format
echo "Test 2: Standard Format (Multiple Items)"
echo "-------------------------------------------"
echo "Input: Separate items for each service"
echo ""

curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Neue Fenster einbauen",
        "answers": ["Holzfenster, Altbau"]
      },
      {
        "question": "Boden erneuern",
        "answers": ["Wohnzimmer, ca. 30qm"]
      },
      {
        "question": "Badezimmer renovieren",
        "answers": ["Fliesen, Dusche, WC komplett neu"]
      }
    ]
  }' | jq '.'

echo ""
echo ""
echo "=========================================="
echo "Expected Results:"
echo "=========================================="
echo ""
echo "Test 1 should now:"
echo "  ✓ Extract 3 separate sectors from the single answer"
echo "  ✓ Show full text (no truncation)"
echo "  ✓ Higher confidence scores (0.5-0.95)"
echo ""
echo "Test 2 should:"
echo "  ✓ Return 3 separate result arrays"
echo "  ✓ Each with specific matches"
echo ""
