#!/bin/bash

# Test API Semantic Search Endpoint
# Usage: ./test_api.sh

API_URL="http://localhost:3000/api/v1/semantic_search"
API_KEY="your-api-key-here"  # Replace with actual API key

echo "=========================================="
echo "Semantic Search API Test Suite"
echo "=========================================="
echo ""

# Test 1: Car Rental (Transportation)
echo "Test 1: Car Rental Request"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Ich brauche ein Auto für 3 Tage in Berlin",
        "answers": ["Abholung morgen, Rückgabe am Freitag"]
      }
    ]
  }' | jq '.'
echo ""
echo ""

# Test 2: Painting Service (Renovation)
echo "Test 2: Interior Painting Request"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Wohnung innen streichen lassen",
        "answers": ["Ca. 120qm, Wohnzimmer und Küche"]
      }
    ]
  }' | jq '.'
echo ""
echo ""

# Test 3: Window Installation (Construction)
echo "Test 3: Window & Door Installation"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Neue Fenster und Türen einbauen",
        "answers": ["Holzfenster, 5 Stück, Altbau"]
      }
    ]
  }' | jq '.'
echo ""
echo ""

# Test 4: Multiple Items in One Request
echo "Test 4: Multiple Items (Batch)"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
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
  }' | jq '.'
echo ""
echo ""

# Test 5: Ambiguous Request (Testing Validation)
echo "Test 5: Ambiguous/Generic Request"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Ich brauche Hilfe",
        "answers": ["Schnell bitte"]
      }
    ]
  }' | jq '.'
echo ""
echo ""

# Test 6: Complex Multi-Service Request
echo "Test 6: Complex Request (Multiple Services)"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Badezimmer komplett sanieren",
        "answers": ["Fliesen, Sanitär, Elektrik, alles neu machen"]
      }
    ]
  }' | jq '.'
echo ""
echo ""

# Test 7: Edge Case - Empty Answers
echo "Test 7: Edge Case - Empty Answers"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Umzug organisieren",
        "answers": []
      }
    ]
  }' | jq '.'
echo ""
echo ""

# Test 8: Edge Case - Very Short Request
echo "Test 8: Edge Case - Minimal Info"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [
      {
        "question": "Maler",
        "answers": ["Berlin"]
      }
    ]
  }' | jq '.'
echo ""
echo ""

# Test 9: Error Case - Invalid API Key
echo "Test 9: Error Case - Invalid API Key"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: invalid-key" \
  -d '{
    "items": [
      {
        "question": "Test",
        "answers": ["Test"]
      }
    ]
  }' | jq '.'
echo ""
echo ""

# Test 10: Error Case - Malformed JSON
echo "Test 10: Error Case - Malformed Request"
echo "-------------------------------------------"
curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "invalid": "structure"
  }' | jq '.'
echo ""
echo ""

echo "=========================================="
echo "Test Suite Complete"
echo "=========================================="
