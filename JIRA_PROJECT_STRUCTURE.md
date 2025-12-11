# Sector Classifier - JIRA Project Structure

## Project Overview
**Project Name:** Sector Intelligence Platform  
**Project Key:** SIP  
**Project Type:** Software Development  
**Team:** Backend + AI/ML  

---

## Epic Structure

### Epic 1: Semantic Search API Enhancement
**Epic Key:** SIP-1  
**Priority:** Highest  
**Status:** Done  
**Story Points:** 34  
**Labels:** `backend`, `api`, `ai-ml`, `enhancement`

**Description:**
Improve the semantic search endpoint to handle flexible inputs, better matching quality, and intelligent fallback mechanisms.

**Business Value:**
- Increase match accuracy from ~60% to ~90%
- Support multiple input formats
- Reduce manual classification needs

---

### Epic 2: Match Validation System
**Epic Key:** SIP-2  
**Priority:** High  
**Status:** Done  
**Story Points:** 21  
**Labels:** `backend`, `ai-ml`, `validation`, `new-feature`

**Description:**
Implement AI-powered validation system to verify match quality and provide suggestions for improvements.

**Business Value:**
- Reduce false positives by 80%
- Automated quality control
- Self-healing system with retry logic

---

### Epic 3: Request Logging & Analytics
**Epic Key:** SIP-3  
**Priority:** High  
**Status:** Done  
**Story Points:** 13  
**Labels:** `backend`, `monitoring`, `database`

**Description:**
Implement comprehensive logging system to track classification pipeline steps, validator decisions, and API responses.

**Business Value:**
- Full observability of AI decisions
- Debug capabilities
- Analytics for model improvement

---

### Epic 4: Admin UI/UX Complete Redesign
**Epic Key:** SIP-4  
**Priority:** High  
**Status:** Done  
**Story Points:** 34  
**Labels:** `frontend`, `ui-ux`, `design`, `refactor`

**Description:**
Complete redesign of admin interface with modern, professional design system, improved information architecture, and English localization.

**Business Value:**
- Improved user experience
- Faster information access
- Professional appearance
- Better readability (light theme)

---

### Epic 5: Generic Question Handling
**Epic Key:** SIP-5  
**Priority:** Medium  
**Status:** Done  
**Story Points:** 13  
**Labels:** `backend`, `ai-ml`, `enhancement`

**Description:**
Improve system's ability to handle generic questions (like "Sonstiges") and detect multiple services in a single request.

**Business Value:**
- Support additional input formats
- Better multi-service detection
- Increased classification accuracy

---

## Detailed Task Breakdown

---

## EPIC 1: Semantic Search API Enhancement (SIP-1)

### Task SIP-1.1: Implement Direct Text Matching
**Type:** Story  
**Priority:** High  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `api`, `optimization`

**Description:**
Add direct text matching capability before using AI/embeddings for common, exact sector names.

**Acceptance Criteria:**
- [ ] Match exact industry names directly from database
- [ ] Case-insensitive matching
- [ ] Skip AI classification for exact matches
- [ ] Response time < 100ms for direct matches

**Technical Details:**
- File: `app/controllers/api/v1/semantic_search_controller.rb`
- Method: `match_by_direct_text(sector)`
- Uses: `Industry.where('name ILIKE ?', sector_name)`

**Testing:**
```bash
curl -X POST /api/v1/semantic_search \
  -d '{"items": [{"question": "Autovermietung", "answers": []}]}'
# Expected: Direct match, score: 1.0
```

---

### Task SIP-1.2: Implement Elasticsearch Vector Search
**Type:** Story  
**Priority:** Highest  
**Story Points:** 8  
**Status:** Done  
**Labels:** `backend`, `elasticsearch`, `ai-ml`

**Description:**
Integrate Elasticsearch KNN search for semantic matching using Ollama embeddings.

**Acceptance Criteria:**
- [ ] Generate embeddings using Ollama
- [ ] Perform KNN search in Elasticsearch
- [ ] Configurable minimum score threshold (default: 0.82)
- [ ] Return top 3 candidates
- [ ] Handle edge cases (empty results, ES unavailable)

**Technical Details:**
- File: `app/controllers/api/v1/semantic_search_controller.rb`
- Method: `search_via_elasticsearch(query_vec, log:)`
- Environment: `SEMANTIC_MIN_VECTOR_SCORE=0.82`
- Dependencies: Elasticsearch 8.x, Ollama

**Testing:**
```bash
# Test vector search
curl -X POST /api/v1/semantic_search \
  -d '{"items": [{"question": "Ich brauche jemanden der mein Auto repariert", "answers": []}]}'
# Expected: Match "KFZ-Reparatur" with high score
```

---

### Task SIP-1.3: Implement Textual Fallback Search
**Type:** Story  
**Priority:** Medium  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `fallback`

**Description:**
Add text-based fallback search when vector search fails or returns low scores.

**Acceptance Criteria:**
- [ ] Use PostgreSQL full-text search
- [ ] Lower threshold than vector search (default: 0.6)
- [ ] Only trigger if vector search fails
- [ ] Log fallback usage for monitoring

**Technical Details:**
- File: `app/controllers/api/v1/semantic_search_controller.rb`
- Method: `search_fallback(query_vec, log:)`
- Environment: `SEMANTIC_MIN_TEXT_SCORE=0.6`

---

### Task SIP-1.4: Enhance Embeddings Generation Task
**Type:** Story  
**Priority:** High  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `database`, `ai-ml`

**Description:**
Improve embeddings rake task to generate richer embeddings including multiple industry attributes.

**Acceptance Criteria:**
- [ ] Include industry name, code, category, description
- [ ] Truncate terms to avoid Postgres index size errors
- [ ] Batch processing for performance
- [ ] Progress reporting
- [ ] Error handling and retry logic

**Technical Details:**
- File: `lib/tasks/embeddings.rake`
- Command: `rake embeddings:generate`
- Batch size: 100 records
- Embedding model: Ollama (mxbai-embed-large)

**Migration:**
```ruby
# Truncate term field to max 2700 chars
t.text :term, limit: 2700
```

---

### Task SIP-1.5: Add Pipeline Logging
**Type:** Story  
**Priority:** Medium  
**Story Points:** 3  
**Status:** Done  
**Labels:** `backend`, `monitoring`

**Description:**
Log each step of the classification pipeline for debugging and analytics.

**Acceptance Criteria:**
- [ ] Log classification results
- [ ] Log search method used (direct, vector, text)
- [ ] Log scores at each step
- [ ] Store in JSONB column for flexibility

**Technical Details:**
- Column: `pipeline_steps` (JSONB)
- Stored per request
- Accessible via admin UI

---

### Task SIP-1.6: Add Retry Logic with Suggestions
**Type:** Story  
**Priority:** Medium  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `ai-ml`, `resilience`

**Description:**
Implement retry mechanism when validator suggests alternative sector names.

**Acceptance Criteria:**
- [ ] Retry search with suggested sector names
- [ ] Maximum 1 retry per sector
- [ ] Log retry attempts
- [ ] Return best result from all attempts

**Technical Details:**
- Uses validator suggestions
- Integrated in `validate_match` method
- Prevents infinite loops

---

### Task SIP-1.7: Environment Configuration
**Type:** Task  
**Priority:** Low  
**Story Points:** 1  
**Status:** Done  
**Labels:** `backend`, `configuration`

**Description:**
Add environment variables for threshold configuration.

**Acceptance Criteria:**
- [ ] `SEMANTIC_MIN_VECTOR_SCORE` variable
- [ ] `SEMANTIC_MIN_TEXT_SCORE` variable
- [ ] Default values set
- [ ] Documentation updated

**Technical Details:**
```ruby
MIN_VECTOR_SCORE = ENV.fetch("SEMANTIC_MIN_VECTOR_SCORE", "0.82").to_f
MIN_TEXT_SCORE   = ENV.fetch("SEMANTIC_MIN_TEXT_SCORE", "0.6").to_f
```

---

### Task SIP-1.8: API Documentation
**Type:** Task  
**Priority:** Low  
**Story Points:** 2  
**Status:** Done  
**Labels:** `documentation`

**Description:**
Create comprehensive API testing guide and documentation.

**Acceptance Criteria:**
- [ ] Endpoint documentation
- [ ] Request/response examples
- [ ] Test scenarios documented
- [ ] Error codes documented

**Deliverables:**
- `API_TESTING.md`
- Test scripts (bash + Python)

---

## EPIC 2: Match Validation System (SIP-2)

### Task SIP-2.1: Create MatchValidator Service
**Type:** Story  
**Priority:** Highest  
**Story Points:** 8  
**Status:** Done  
**Labels:** `backend`, `ai-ml`, `new-feature`

**Description:**
Create AI-powered service to validate if matched industry fits the requested sector.

**Acceptance Criteria:**
- [ ] Use Ollama LLM for validation
- [ ] Return JSON with valid/invalid + reason
- [ ] Provide alternative suggestions if invalid
- [ ] Handle edge cases (nil match, errors)

**Technical Details:**
- File: `app/services/match_validator.rb`
- Model: Ollama (llama3.2)
- Output: JSON with `valid`, `reason`, `suggestedSectorNames`

**Validation Prompt:**
```
Given:
- Sector: {sector_name}
- Industry: {industry_name}
- Original request: {original_text}

Is this a good match? Provide reasoning.
```

---

### Task SIP-2.2: Integrate Validator in Search Pipeline
**Type:** Story  
**Priority:** High  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `integration`

**Description:**
Integrate MatchValidator into the semantic search pipeline.

**Acceptance Criteria:**
- [ ] Validate every match before returning
- [ ] Handle invalid matches (retry or mark)
- [ ] Log validation results
- [ ] Preserve match if validator fails

**Technical Details:**
- Called in `run_pipeline_for_item`
- Logs stored in `validator_logs` JSONB column

---

### Task SIP-2.3: Add Validator Logging
**Type:** Story  
**Priority:** Medium  
**Story Points:** 3  
**Status:** Done  
**Labels:** `backend`, `monitoring`

**Description:**
Store detailed validation logs for each request.

**Acceptance Criteria:**
- [ ] Log validator decision (valid/invalid)
- [ ] Log reasoning
- [ ] Log suggestions if provided
- [ ] Timestamp each validation

**Technical Details:**
- Column: `validator_logs` (JSONB array)
- Format:
```json
{
  "score": 0.85,
  "sector": {...},
  "industry": {...},
  "result": {
    "valid": true,
    "reason": "...",
    "suggestions": [...]
  },
  "timestamp": "2025-12-10T..."
}
```

---

### Task SIP-2.4: Handle Validator Suggestions
**Type:** Story  
**Priority:** Medium  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `enhancement`

**Description:**
Implement logic to retry search with validator suggestions.

**Acceptance Criteria:**
- [ ] Extract suggestions from validator response
- [ ] Retry search with each suggestion
- [ ] Return best alternative if found
- [ ] Log retry results

**Technical Details:**
- Max 3 suggestions processed
- Only retry if original match was invalid
- Compare scores to select best option

---

## EPIC 3: Request Logging & Analytics (SIP-3)

### Task SIP-3.1: Add Logging Columns to Database
**Type:** Story  
**Priority:** High  
**Story Points:** 3  
**Status:** Done  
**Labels:** `backend`, `database`, `migration`

**Description:**
Add JSONB columns to store detailed logging information.

**Acceptance Criteria:**
- [ ] Add `response_payload` JSONB column
- [ ] Add `validator_logs` JSONB column
- [ ] Add `pipeline_steps` JSONB column
- [ ] Add index on `created_at` for performance
- [ ] Migration is reversible

**Technical Details:**
- Migration: `20251210110254_add_semantic_logging_to_request_classification_logs.rb`
- Table: `request_classification_logs`

```ruby
add_column :request_classification_logs, :response_payload, :jsonb
add_column :request_classification_logs, :validator_logs, :jsonb, default: []
add_column :request_classification_logs, :pipeline_steps, :jsonb, default: []
add_index :request_classification_logs, :created_at
```

---

### Task SIP-3.2: Update RequestClassificationLog Model
**Type:** Task  
**Priority:** Medium  
**Story Points:** 2  
**Status:** Done  
**Labels:** `backend`, `model`

**Description:**
Update model to handle JSONB columns correctly.

**Acceptance Criteria:**
- [ ] Remove manual serialization (Postgres handles it)
- [ ] Add validations if needed
- [ ] Test JSONB storage and retrieval

**Technical Details:**
- File: `app/models/request_classification_log.rb`
- Removed: Manual `serialize` calls
- PostgreSQL natively supports JSON

---

### Task SIP-3.3: Implement Logging in Controller
**Type:** Story  
**Priority:** High  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `controller`

**Description:**
Update controller to log all relevant information during request processing.

**Acceptance Criteria:**
- [ ] Log initial classification
- [ ] Log each search attempt
- [ ] Log validator results
- [ ] Log final response
- [ ] Handle logging failures gracefully

**Technical Details:**
- Method: `log_classification(text, raw_response)`
- Rescue blocks prevent logging failures from breaking requests

---

### Task SIP-3.4: Add Statistics to Admin Controller
**Type:** Story  
**Priority:** Medium  
**Story Points:** 3  
**Status:** Done  
**Labels:** `backend`, `admin`, `analytics`

**Description:**
Add statistics calculations for dashboard display.

**Acceptance Criteria:**
- [ ] Calculate request stats (total, OK rate, recent)
- [ ] Calculate semantic stats (validators, unmatched)
- [ ] Calculate average scores
- [ ] Optimize queries (avoid N+1)

**Technical Details:**
- File: `app/controllers/admin/classification_requests_controller.rb`
- Methods: `build_request_stats`, `build_semantic_stats`
- Uses: Postgres JSONB queries

```ruby
# Example query
unmatched = scope.where("response_payload -> 'results' @> ?", 
                        [{ match: nil }].to_json).count
```

---

## EPIC 4: Admin UI/UX Complete Redesign (SIP-4)

### Task SIP-4.1: Design System Creation
**Type:** Story  
**Priority:** Highest  
**Story Points:** 8  
**Status:** Done  
**Labels:** `frontend`, `design`, `css`

**Description:**
Create comprehensive design system with CSS variables, color palette, typography, and component styles.

**Acceptance Criteria:**
- [ ] Light theme (high contrast, good readability)
- [ ] CSS variables for easy theming
- [ ] Professional color palette
- [ ] Consistent typography system
- [ ] Reusable component styles
- [ ] Responsive design
- [ ] Modern animations

**Technical Details:**
- File: `public/admin.css`
- Uses: CSS custom properties (variables)
- Fonts: Inter (UI), JetBrains Mono (code)
- External: Bootstrap 5.3.3 for grid/utilities

**Color Palette:**
```css
--color-bg-primary: #f8f9fa;     /* Light grey background */
--color-surface: #ffffff;         /* White cards */
--color-text-primary: #1f2937;   /* Dark text */
--color-accent: #3b82f6;         /* Blue accent */
--color-success: #10b981;        /* Green */
--color-danger: #ef4444;         /* Red */
```

---

### Task SIP-4.2: Layout Redesign
**Type:** Story  
**Priority:** High  
**Story Points:** 5  
**Status:** Done  
**Labels:** `frontend`, `layout`

**Description:**
Complete redesign of admin layout with sidebar navigation and modern structure.

**Acceptance Criteria:**
- [ ] Fixed sidebar navigation
- [ ] Icon-based menu
- [ ] Active state indicators
- [ ] Responsive (hide sidebar on mobile)
- [ ] Professional branding
- [ ] All text in English

**Technical Details:**
- File: `app/views/layouts/admin.html.erb`
- Structure: Grid layout (280px sidebar + flex content)
- Navigation sections: Overview, Management, Monitoring

---

### Task SIP-4.3: Dashboard Page Redesign
**Type:** Story  
**Priority:** High  
**Story Points:** 5  
**Status:** Done  
**Labels:** `frontend`, `dashboard`

**Description:**
Redesign dashboard with modern cards, statistics, and overview.

**Acceptance Criteria:**
- [ ] Statistics cards with icons
- [ ] Color-coded metrics
- [ ] Recent requests table
- [ ] Quick actions
- [ ] English localization

**Technical Details:**
- File: `app/views/admin/dashboard/index.html.erb`
- Components: Stats cards, tables, badges

---

### Task SIP-4.4: Classification Requests Page Redesign
**Type:** Story  
**Priority:** Highest  
**Story Points:** 8  
**Status:** Done  
**Labels:** `frontend`, `monitoring`

**Description:**
Complete redesign of classification requests page with better information architecture.

**Acceptance Criteria:**
- [ ] Overview statistics section
- [ ] Filterable requests table
- [ ] Expandable semantic validator logs
- [ ] JSON pretty-printing with syntax highlighting
- [ ] Timeline view
- [ ] Better readability and organization

**Technical Details:**
- File: `app/views/admin/classification_requests/index.html.erb`
- Features: Accordions, code blocks, badges
- Uses: Bootstrap accordion component

---

### Task SIP-4.5: Industries Pages Redesign
**Type:** Story  
**Priority:** Medium  
**Story Points:** 5  
**Status:** Done  
**Labels:** `frontend`, `management`

**Description:**
Redesign industries index, new, and edit pages.

**Acceptance Criteria:**
- [ ] Modern table design
- [ ] CSV import section
- [ ] Form with placeholders
- [ ] Back navigation
- [ ] English localization

**Technical Details:**
- Files: 
  - `app/views/admin/industries/index.html.erb`
  - `app/views/admin/industries/new.html.erb`
  - `app/views/admin/industries/edit.html.erb`
  - `app/views/admin/industries/_form.html.erb`

---

### Task SIP-4.6: Projects Pages Redesign
**Type:** Story  
**Priority:** Medium  
**Story Points:** 5  
**Status:** Done  
**Labels:** `frontend`, `management`

**Description:**
Redesign projects pages including show page with API keys and industries management.

**Acceptance Criteria:**
- [ ] Projects index with table
- [ ] Project show page with tabs/sections
- [ ] API keys management UI
- [ ] Industries assignment UI
- [ ] Recent requests preview
- [ ] Forms with modern styling

**Technical Details:**
- Files:
  - `app/views/admin/projects/index.html.erb`
  - `app/views/admin/projects/show.html.erb`
  - `app/views/admin/projects/new.html.erb`
  - `app/views/admin/projects/edit.html.erb`
  - `app/views/admin/projects/_form.html.erb`

---

### Task SIP-4.7: Extract CSS to External File
**Type:** Task  
**Priority:** High  
**Story Points:** 3  
**Status:** Done  
**Labels:** `frontend`, `refactor`

**Description:**
Extract all inline CSS from ERB files to external stylesheet.

**Acceptance Criteria:**
- [ ] No inline styles in ERB files
- [ ] All CSS in external file
- [ ] Proper linking in layout
- [ ] Static file serving configured

**Technical Details:**
- From: Inline `<style>` tags
- To: `public/admin.css`
- Link: `<link href="/admin.css" rel="stylesheet">`

---

### Task SIP-4.8: Asset Pipeline Configuration
**Type:** Task  
**Priority:** High  
**Story Points:** 2  
**Status:** Done  
**Labels:** `backend`, `configuration`, `bugfix`

**Description:**
Fix asset serving for Rails API-only application.

**Acceptance Criteria:**
- [ ] Remove Sprockets-dependent config
- [ ] Move CSS to public directory
- [ ] Update layout to use static path
- [ ] No NoMethodError on startup

**Technical Details:**
- Removed: `config/initializers/assets.rb`
- Removed: `app/assets/stylesheets/application.css`
- Moved: `app/assets/stylesheets/admin.css` → `public/admin.css`
- Rails serves `public/` files directly

---

### Task SIP-4.9: Internationalization (i18n)
**Type:** Task  
**Priority:** Medium  
**Story Points:** 2  
**Status:** Done  
**Labels:** `frontend`, `i18n`

**Description:**
Translate all Portuguese/German text to English.

**Acceptance Criteria:**
- [ ] All UI text in English
- [ ] Consistent terminology
- [ ] No mixed languages

**Examples:**
- "Pedidos de Classificação" → "Classification Requests"
- "Indústrias" → "Industries"
- "Projetos" → "Projects"

---

## EPIC 5: Generic Question Handling (SIP-5)

### Task SIP-5.1: Improve LeadClassifier Prompt
**Type:** Story  
**Priority:** High  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `ai-ml`, `enhancement`

**Description:**
Enhance AI classifier prompt to handle generic questions and use German industry terms.

**Acceptance Criteria:**
- [ ] Ignore generic terms (Sonstiges, Other, etc.)
- [ ] Focus on actual service content
- [ ] Use German industry names matching database
- [ ] Detect multiple services in one request
- [ ] Filter out product purchases (non-services)
- [ ] Provide concrete examples in prompt

**Technical Details:**
- File: `app/services/lead_classifier.rb`
- Updated: `PROMPT` constant
- Added: Examples for "Sonstiges" handling
- Added: Service vs product distinction

**Key Instructions:**
```
- Nutze DEUTSCHE Branchennamen (Malerbetriebe, Solartechnik)
- Ignoriere generische Begriffe (Sonstiges, Andere)
- Fokussiere auf DIENSTLEISTUNGEN, nicht Produktkäufe
- Bei mehreren Services: erkenne jeden einzeln
```

---

### Task SIP-5.2: Implement Fallback Sector Extraction
**Type:** Story  
**Priority:** Medium  
**Story Points:** 5  
**Status:** Done  
**Labels:** `backend`, `enhancement`

**Description:**
Add intelligent fallback when AI can't extract sectors from generic questions.

**Acceptance Criteria:**
- [ ] Detect generic questions (≤2 words)
- [ ] Focus on answers array when question is generic
- [ ] Split answers by common separators (und, comma, period)
- [ ] Extract multiple service phrases
- [ ] Avoid truncation (up to 150 chars)
- [ ] Higher confidence than simple fallback (0.5 vs 0.3)

**Technical Details:**
- File: `app/controllers/api/v1/semantic_search_controller.rb`
- Method: `extract_fallback_sectors(text, item)`
- Logic:
  1. Check if question is generic
  2. Parse answers for multiple services
  3. Split by "und", ",", ".", ";"
  4. Return up to 3 service phrases

---

### Task SIP-5.3: Fix Text Truncation Issue
**Type:** Bug  
**Priority:** High  
**Story Points:** 2  
**Status:** Done  
**Labels:** `backend`, `bugfix`

**Description:**
Fix issue where sector_name was truncated at 10 words, losing important context.

**Acceptance Criteria:**
- [ ] No arbitrary word limits
- [ ] Preserve full text (up to reasonable character limit)
- [ ] Use 150 characters for sector_name
- [ ] Full text always in intent field

**Before:**
```ruby
short = text.split(/\s+/).first(10).join(" ")  # Only 10 words!
```

**After:**
```ruby
sector_name = text.length > 150 ? "#{text[0..147]}..." : text
```

---

### Task SIP-5.4: Add Sonstiges Test Cases
**Type:** Task  
**Priority:** Low  
**Story Points:** 1  
**Status:** Done  
**Labels:** `testing`, `documentation`

**Description:**
Create specific test cases and documentation for generic question handling.

**Deliverables:**
- [ ] Test script: `test_sonstiges.sh`
- [ ] Test script: `test_mixed_services.sh`
- [ ] Documentation: `CHANGELOG_SONSTIGES.md`
- [ ] Examples in `API_TESTING.md`

---

## Labels Guide

### Priority Labels
- `p0-critical` - Production blocker
- `p1-high` - High priority
- `p2-medium` - Medium priority
- `p3-low` - Low priority, nice-to-have

### Component Labels
- `backend` - Backend/API work
- `frontend` - UI/UX work
- `database` - Database schema/queries
- `ai-ml` - AI/ML related
- `api` - API endpoint changes
- `admin` - Admin panel features

### Type Labels
- `new-feature` - New functionality
- `enhancement` - Improvement to existing feature
- `bugfix` - Bug fix
- `refactor` - Code refactoring
- `documentation` - Documentation only
- `testing` - Test creation/improvement

### Technical Labels
- `elasticsearch` - Elasticsearch related
- `monitoring` - Logging/monitoring
- `validation` - Validation logic
- `configuration` - Config changes
- `migration` - Database migration
- `css` - CSS/styling
- `i18n` - Internationalization

### Status Labels
- `ready-for-dev` - Ready to start
- `in-progress` - Currently being worked on
- `in-review` - Code review needed
- `blocked` - Blocked by dependency
- `done` - Completed

---

## Sprint Planning

### Sprint 1: Core API Improvements (2 weeks)
**Focus:** Epic 1 & 2  
**Total Story Points:** 55  

**Tasks:**
- SIP-1.1 → SIP-1.7 (Semantic Search)
- SIP-2.1 → SIP-2.4 (Match Validator)

**Goals:**
- Working semantic search with validation
- 80%+ match accuracy

---

### Sprint 2: Logging & Monitoring (1 week)
**Focus:** Epic 3  
**Total Story Points:** 13  

**Tasks:**
- SIP-3.1 → SIP-3.4 (Logging system)

**Goals:**
- Full observability
- Admin can see all pipeline decisions

---

### Sprint 3: UI/UX Redesign Part 1 (2 weeks)
**Focus:** Epic 4 (Part 1)  
**Total Story Points:** 23  

**Tasks:**
- SIP-4.1 → SIP-4.4 (Design system, layout, main pages)

**Goals:**
- Modern design system
- Dashboard and main pages redesigned

---

### Sprint 4: UI/UX Redesign Part 2 (1 week)
**Focus:** Epic 4 (Part 2)  
**Total Story Points:** 12  

**Tasks:**
- SIP-4.5 → SIP-4.9 (Remaining pages, i18n, assets)

**Goals:**
- All pages redesigned
- English localization complete

---

### Sprint 5: Generic Questions & Polish (1 week)
**Focus:** Epic 5  
**Total Story Points:** 13  

**Tasks:**
- SIP-5.1 → SIP-5.4 (Sonstiges handling)
- Final testing and documentation

**Goals:**
- Support all input formats
- Production-ready system

---

## Definition of Done

### For All Tasks:
- [ ] Code implemented and tested
- [ ] Code reviewed by peer
- [ ] Unit tests written (if applicable)
- [ ] Integration tests passed
- [ ] Documentation updated
- [ ] No new warnings or errors
- [ ] Merged to main branch

### For Frontend Tasks:
- [ ] Responsive design verified
- [ ] Cross-browser tested (Chrome, Firefox, Safari)
- [ ] Accessibility checked
- [ ] All text in English

### For Backend Tasks:
- [ ] API endpoint documented
- [ ] Error handling implemented
- [ ] Logging added
- [ ] Performance acceptable (<500ms for API calls)

### For AI/ML Tasks:
- [ ] Model performance measured
- [ ] Edge cases handled
- [ ] Fallback logic implemented
- [ ] Costs considered (API calls)

---

## Technical Dependencies

### External Services:
- **Ollama** - LLM for classification and validation
  - Models: llama3.2, mxbai-embed-large
  - Version: Latest stable
  
- **Elasticsearch** - Vector search
  - Version: 8.x
  - KNN search support required

- **PostgreSQL** - Database
  - Version: 14+
  - JSONB support required

### Ruby Gems:
- `rails` (7.1+)
- `elasticsearch` (8.x)
- `pg` (PostgreSQL adapter)
- `httparty` (HTTP requests)

### Frontend:
- Bootstrap 5.3.3
- Google Fonts (Inter, JetBrains Mono)

---

## Risk Management

### High Risk Items:
1. **Ollama Availability**
   - Risk: Service downtime affects all AI features
   - Mitigation: Implement caching, fallback to simpler matching

2. **Elasticsearch Performance**
   - Risk: Large dataset may slow down vector search
   - Mitigation: Optimize index, use sharding if needed

3. **False Positives in Matching**
   - Risk: Low-quality matches returned to users
   - Mitigation: MatchValidator, confidence thresholds

### Medium Risk Items:
1. **Browser Compatibility**
   - Risk: CSS may not work in older browsers
   - Mitigation: Use Bootstrap, avoid bleeding-edge CSS

2. **Database Migration**
   - Risk: Adding JSONB columns to large table
   - Mitigation: Test on staging, run during low-traffic hours

---

## Success Metrics

### Performance Metrics:
- Match accuracy: **>90%**
- API response time: **<2s** (p95)
- Validator accuracy: **>85%**
- False positive rate: **<10%**

### User Experience Metrics:
- Admin page load time: **<1s**
- Time to find information: **<30s**
- User satisfaction: **>4/5**

### Technical Metrics:
- Test coverage: **>80%**
- Zero critical bugs in production
- 99.9% uptime

---

## Post-Launch Tasks

### Phase 1: Monitoring (Week 1-2)
- [ ] Monitor error rates
- [ ] Track match quality
- [ ] Gather user feedback
- [ ] Fine-tune thresholds

### Phase 2: Optimization (Week 3-4)
- [ ] Optimize slow queries
- [ ] Cache frequent searches
- [ ] Batch API calls where possible
- [ ] Reduce Ollama API calls

### Phase 3: Enhancement (Month 2+)
- [ ] Add more industries to database
- [ ] Improve validator prompt based on data
- [ ] Add analytics dashboard
- [ ] Export functionality

---

## Team Assignments

### Backend Team:
- Lead: [Name]
- Tasks: Epic 1, 2, 3, 5
- Skills: Ruby on Rails, PostgreSQL, AI/ML

### Frontend Team:
- Lead: [Name]
- Tasks: Epic 4
- Skills: HTML/CSS, Bootstrap, UI/UX design

### DevOps:
- Lead: [Name]
- Responsibilities: Elasticsearch setup, deployment, monitoring

### QA:
- Lead: [Name]
- Responsibilities: Test all epics, write test cases

---

## Total Project Statistics

**Total Epics:** 5  
**Total Tasks:** 39  
**Total Story Points:** 115  
**Estimated Duration:** 7-8 weeks  
**Team Size:** 4-6 developers  

**Status:** ✅ All Complete
