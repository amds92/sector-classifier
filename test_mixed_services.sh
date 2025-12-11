#!/bin/bash

# Test mixed services and product purchases
# Tests the improved classifier's ability to:
# 1. Use correct German industry names (Malerbetriebe, Solartechnik)
# 2. Filter out product purchases (iPhone)
# 3. Focus only on services/handwerk

API_URL="http://localhost:3000/api/v1/semantic_search"
API_KEY="your-api-key-here"  # Replace with actual API key

echo "=========================================="
echo "Testing Mixed Services + Product Purchase"
echo "=========================================="
echo ""

echo "Test: Services (Painting, Solar) + Product (iPhone)"
echo "-------------------------------------------"
echo "Expected Results:"
echo "  ✓ Malerbetriebe (painting service)"
echo "  ✓ Solartechnik (solar installation)"
echo "  ✗ iPhone IGNORED (not a service)"
echo ""

curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [{
      "question": "Sonstiges",
      "answers": ["Ich möchte das Innere meines Hauses streichen lassen und Solarpaneele installieren. Außerdem bin ich daran interessiert, ein iPhone 17 Pro Max zu kaufen."]
    }]
  }' | jq '.'

echo ""
echo ""
echo "=========================================="
echo "Expected Improvements:"
echo "=========================================="
echo ""
echo "Before (OLD):"
echo "  - Innensanierung (generic) → match: null"
echo "  - Solarinstallation (wrong name) → match: null"
echo "  - Smartphones & Electronics (English!) → match: null"
echo ""
echo "After (NEW):"
echo "  - Malerbetriebe → match: industry (9849)"
echo "  - Solartechnik → match: industry (14473)"
echo "  - iPhone → IGNORED (not in results)"
echo ""
echo "Available Industries in DB:"
echo "  - Malerbetriebe (9849)"
echo "  - Solartechnik (14473)"
echo "  - Smartphonereparaturen (72085) - only repairs, not sales"
echo ""
