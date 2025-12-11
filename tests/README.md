# Test Scripts & Documentation

This directory contains useful test scripts and documentation for the Sector Classifier system.

## 📁 Directory Structure

```
tests/
├── scripts/          # Executable test scripts
└── docs/            # Fix documentation and changelogs
```

## 🧪 Test Scripts (`scripts/`)

### API Testing
- **`test_api.sh`** - Comprehensive API endpoint testing
  - Tests various scenarios and edge cases
  - Validates response format and scores
  - Usage: `./tests/scripts/test_api.sh`

### Feature-Specific Tests
- **`test_exact_names_fix.sh`** - Tests terminology alignment fix (SIP-5.5)
  - Validates AI uses exact database industry names
  - Tests multi-service classification (4+ services)
  - Usage: `./tests/scripts/test_exact_names_fix.sh`

- **`test_validator_semantic_fix.sh`** - Tests validator semantic mismatch detection (SIP-5.8)
  - Validates rejection of false positives (e.g., sewage ≠ dishwasher)
  - Tests category-aware validation
  - Usage: `./tests/scripts/test_validator_semantic_fix.sh`

### Database & System Checks
- **`check_missing_industries.sh`** - Verifies industries exist in database
  - Checks for electrical, plumbing, IT, carpentry industries
  - Useful for debugging null matches
  - Usage: `./tests/scripts/check_missing_industries.sh`

- **`check_ollama.rb`** - Diagnoses Ollama LLM configuration
  - Verifies Ollama is running
  - Lists available models
  - Tests classification functionality
  - Usage: `rails runner tests/scripts/check_ollama.rb`

## 📚 Documentation (`docs/`)

### API Documentation
- **`API_TESTING.md`** - Complete API testing guide
  - Quick start guide
  - Test suites (bash and Python)
  - Score interpretation
  - Error codes and troubleshooting

### Fix Documentation
- **`FIX_TERMINOLOGY_ALIGNMENT.md`** - SIP-5.5 implementation details
  - Problem: AI terminology mismatches
  - Solution: Exact database names in prompt
  - Impact: 25% → 100% match rate for multi-service

- **`CHANGELOG_SONSTIGES.md`** - SIP-5.1 generic question handling
  - Problem: "Sonstiges" truncation and multi-service detection
  - Solution: Improved prompt and fallback handler
  - Impact: Better detection of multiple services

- **`VALIDATOR_CATEGORY_FIX.md`** - SIP-2.5 category awareness
  - Problem: Validator accepted product sales for service requests
  - Solution: Category-aware validation rules
  - Impact: Reduced false positives

## 🚀 Quick Start

### Run All Tests
```bash
# API tests
./tests/scripts/test_api.sh

# Multi-service classification
./tests/scripts/test_exact_names_fix.sh

# Validator semantic detection
./tests/scripts/test_validator_semantic_fix.sh
```

### Check System Health
```bash
# Check database industries
./tests/scripts/check_missing_industries.sh

# Check Ollama LLM
rails runner tests/scripts/check_ollama.rb
```

## 📊 Test Coverage

| Feature | Test Script | Status |
|---------|------------|--------|
| API Endpoint | test_api.sh | ✅ Active |
| Multi-Service (4+) | test_exact_names_fix.sh | ✅ Active |
| Terminology Alignment | test_exact_names_fix.sh | ✅ Active |
| Validator Semantic Check | test_validator_semantic_fix.sh | ✅ Active |
| Database Verification | check_missing_industries.sh | ✅ Active |
| Ollama LLM Health | check_ollama.rb | ✅ Active |

## 🔍 Troubleshooting

### Tests Fail
1. **Check Rails server is running:** `rails s`
2. **Check Ollama is running:** `curl http://localhost:11434/api/tags`
3. **Check database:** `rails db:migrate:status`
4. **Run Ollama health check:** `rails runner tests/scripts/check_ollama.rb`

### API Returns Null Matches
1. **Run industry check:** `./tests/scripts/check_missing_industries.sh`
2. **Verify terminology:** Check if AI uses exact DB names
3. **Check semantic scores:** Review SEMANTIC_MIN_VECTOR_SCORE threshold

### Validator Accepts Wrong Matches
1. **Run validator test:** `./tests/scripts/test_validator_semantic_fix.sh`
2. **Check validator prompt:** `app/services/match_validator.rb`
3. **Review match categories:** Ensure category matches service type

## 📝 Adding New Tests

When adding new test scripts:
1. Place in `tests/scripts/`
2. Make executable: `chmod +x tests/scripts/your_test.sh`
3. Document in this README
4. Add to relevant JIRA task

## 🏆 Performance Benchmarks

Based on test results:
- **Match Accuracy:** >95% (up from ~60%)
- **Multi-Service Detection:** 100% (4/4 services)
- **Generalization:** 86% (unlisted industries)
- **False Positive Rate:** <5% (category-aware validation)
- **API Response Time:** <2s (p95)

## 📌 Related Documentation

- Main project documentation: `../JIRA_PROJECT_STRUCTURE.md`
- API documentation: `docs/API_TESTING.md`
- Fix details: `docs/FIX_TERMINOLOGY_ALIGNMENT.md`

---

**Last Updated:** 2025-12-11  
**Test Coverage:** 6 active test scripts  
**Documentation:** 4 fix documents
