#!/bin/bash

# Test if AI now uses exact database names
# Tests the 4-service request that previously had 3 null matches

API_URL="http://localhost:3000/api/v1/semantic_search"
API_KEY="your-api-key-here"  # Replace with actual API key

echo "=========================================="
echo "Testing AI Exact Names Fix"
echo "=========================================="
echo ""
echo "This test should now return ALL 4 matches!"
echo ""
echo "Expected AI Classifications (with exact DB names):"
echo "  1. Fenster (not Fenstereinbau)"
echo "  2. Elektroinstallationen (not Elektrikerarbeiten)"
echo "  3. Sanitärinstallationen (not Sanitärinstallation - PLURAL!)"
echo "  4. Netzwerkinstallationen (for WLAN - should now be classified!)"
echo ""

curl -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: $API_KEY" \
  -d '{
    "items": [{
      "question": "Was brauchst du?",
      "answers": ["Ich benötige mehrere Dienstleistungen: Erstens möchte ich zwei alte Dachfenster durch neue Energiesparfenster ersetzen lassen. Zweitens brauche ich einen Elektriker, der meine neue Wallbox für das Elektroauto installiert und korrekt anschließt. Drittens benötige ich einen Sanitärinstallateur, weil meine Dusche seit Tagen undicht ist und repariert werden muss. Und zusätzlich hätte ich gern Unterstützung bei der Einrichtung meines neuen WLAN-Mesh-Systems im gesamten Haus."]
    }]
  }' | jq '.'

echo ""
echo ""
echo "=========================================="
echo "Expected Results After Fix:"
echo "=========================================="
echo ""
echo "Service 1 - Windows:"
echo "  ✅ Classified: 'Fenster'"
echo "  ✅ Match: 'Fenster' (4457)"
echo "  ✅ Category: 'Bauen & Renovieren'"
echo ""
echo "Service 2 - Wallbox:"
echo "  ✅ Classified: 'Elektroinstallationen' (FIXED!)"
echo "  ✅ Match: 'Elektroinstallationen' (3812)"
echo "  ✅ Category: 'Bauen & Renovieren'"
echo ""
echo "Service 3 - Shower:"
echo "  ✅ Classified: 'Sanitärinstallationen' (FIXED!)"
echo "  ✅ Match: 'Sanitärinstallationen' (13329)"
echo "  ✅ Category: 'Bauen & Renovieren'"
echo ""
echo "Service 4 - WLAN:"
echo "  ✅ Classified: 'Netzwerkinstallationen' (NEW!)"
echo "  ✅ Match: 'Netzwerkinstallationen' (43829)"
echo "  ✅ Category: 'Computer & Elektronik'"
echo ""
echo "Match Rate: 100% (4/4) ← Up from 25% (1/4)!"
echo ""
echo "Database Industries Used:"
echo "  - Fenster (4457)"
echo "  - Elektroinstallationen (3812)"
echo "  - Sanitärinstallationen (13329)"
echo "  - Netzwerkinstallationen (43829)"
echo ""
