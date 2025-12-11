#!/bin/bash

echo "============================================"
echo "Checking for missing industries in database"
echo "============================================"
echo ""

echo "1. ELEKTRIKER / ELEKTRO industries:"
echo "-------------------------------------------"
rails runner "
  results = Industry.where('name ILIKE ?', '%elektr%').limit(20)
  if results.any?
    puts results.pluck(:name, :code, :category).map { |n,c,cat| \"  - #{n} (#{c}) [#{cat || 'no category'}]\" }
  else
    puts '  ❌ NO INDUSTRIES FOUND!'
  end
"

echo ""
echo "2. SANITÄR / KLEMPNER industries:"
echo "-------------------------------------------"
rails runner "
  results = Industry.where('name ILIKE ? OR name ILIKE ?', '%sanitär%', '%klempner%').limit(20)
  if results.any?
    puts results.pluck(:name, :code, :category).map { |n,c,cat| \"  - #{n} (#{c}) [#{cat || 'no category'}]\" }
  else
    puts '  ❌ NO INDUSTRIES FOUND!'
  end
"

echo ""
echo "3. WALLBOX / LADESTATION industries:"
echo "-------------------------------------------"
rails runner "
  results = Industry.where('name ILIKE ? OR name ILIKE ?', '%wallbox%', '%ladestation%').limit(20)
  if results.any?
    puts results.pluck(:name, :code, :category).map { |n,c,cat| \"  - #{n} (#{c}) [#{cat || 'no category'}]\" }
  else
    puts '  ❌ NO INDUSTRIES FOUND - checking E-Mobilität'
    emobil = Industry.where('name ILIKE ?', '%mobil%').limit(20)
    if emobil.any?
      puts emobil.pluck(:name, :code, :category).map { |n,c,cat| \"  - #{n} (#{c}) [#{cat || 'no category'}]\" }
    else
      puts '  ❌ NO E-Mobilität INDUSTRIES FOUND!'
    end
  end
"

echo ""
echo "4. WLAN / IT / NETZWERK industries:"
echo "-------------------------------------------"
rails runner "
  results = Industry.where('name ILIKE ? OR name ILIKE ? OR name ILIKE ?', '%wlan%', '%netzwerk%', '%it-service%').limit(20)
  if results.any?
    puts results.pluck(:name, :code, :category).map { |n,c,cat| \"  - #{n} (#{c}) [#{cat || 'no category'}]\" }
  else
    puts '  ❌ NO INDUSTRIES FOUND - checking broader IT'
    it_results = Industry.where('name ILIKE ?', '%it%').limit(20)
    if it_results.any?
      puts it_results.pluck(:name, :code, :category).map { |n,c,cat| \"  - #{n} (#{c}) [#{cat || 'no category'}]\" }
    else
      puts '  ❌ NO IT INDUSTRIES FOUND!'
    end
  end
"

echo ""
echo "5. HEIZUNG / INSTALLATION industries (alternative for Sanitär):"
echo "-------------------------------------------"
rails runner "
  results = Industry.where('name ILIKE ? OR name ILIKE ?', '%heizung%', '%installation%').limit(20)
  if results.any?
    puts results.pluck(:name, :code, :category).map { |n,c,cat| \"  - #{n} (#{c}) [#{cat || 'no category'}]\" }
  else
    puts '  ❌ NO INDUSTRIES FOUND!'
  end
"

echo ""
echo "============================================"
echo "Summary:"
echo "============================================"
echo "If any of these show 'NO INDUSTRIES FOUND',"
echo "it means we need to either:"
echo "  1. Import missing industries to database"
echo "  2. Improve AI to use existing industry names"
echo "  3. Improve semantic search to find similar"
echo ""
