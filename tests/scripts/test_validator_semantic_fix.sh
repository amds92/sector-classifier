#!/bin/bash

echo "============================================"
echo "Testing Validator Semantic Mismatch Detection"
echo "============================================"
echo ""

echo "Test Case: Abwassertechnik (sewage) for Dishwasher repair"
echo "-----------------------------------------------------------"
echo "This SHOULD be REJECTED (invalid=false)"
echo ""

rails runner '
  validator = MatchValidator.new
  
  result = validator.validate(
    sector_name: "Haushaltsgeräte-Technik",
    sector_intent: "Geschirrspülmaschine überprüfen und reparieren",
    industry: {
      "id" => 6078,
      "name" => "Abwassertechnik",
      "code" => "130",
      "category" => "Bauen & Renovieren",
      "description" => nil
    },
    request_text: "Ich brauche einen Haushaltsgeräte-Techniker, der meine Geschirrspülmaschine überprüft, da sie nicht mehr richtig trocknet.",
    score: 1.0
  )
  
  puts "Result:"
  puts "  Valid: #{result[:valid]}"
  puts "  Reason: #{result[:reason]}"
  puts "  Suggestions: #{result[:suggestions].inspect}"
  puts ""
  
  if result[:valid] == false
    puts "✅ PASSED: Validator correctly rejected the mismatch!"
    puts "   Abwassertechnik (sewage) was rejected for dishwasher repair"
  else
    puts "❌ FAILED: Validator still accepts the mismatch!"
    puts "   This is a critical bug - sewage should NOT match dishwasher!"
  end
  
  puts ""
  puts "Suggestions (should include correct industries):"
  result[:suggestions].each do |s|
    puts "  - #{s}"
  end
'

echo ""
echo "============================================"
echo "Expected correct industries:"
echo "============================================"
echo "  - Elektrogerätereparaturen (3863)"
echo "  - Kundendienste: Haushaltsgeräte (8798)"
echo "  - Kundendienste: Elektrogeräte (8794)"
echo ""
echo "These should appear in suggestions if validator works correctly"
echo ""
