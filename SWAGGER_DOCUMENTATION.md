# API Documentation - Swagger/OpenAPI

## Overview

Complete and interactive API documentation using Swagger UI (OpenAPI 3.0).

---

## Accessing the Documentation

### Development

```bash
# Start server
rails s

# Access Swagger UI
http://localhost:3000/api-docs
```

### Production

```
https://your-domain.com/api-docs
```

---

## What's Documented

### ✅ Complete Endpoints

1. **Health Check** (`GET /api/v1/health`)
   - API availability verification

2. **Semantic Search** (`POST /api/v1/semantic_search`)
   - Synchronous mode (immediate response)
   - Asynchronous mode (`?async=true`)
   - Multiple request/response examples
   - Detailed schemas

3. **Job Status** (`GET /api/v1/jobs/:job_id`)
   - Check async job status
   - Retrieve results when complete
   - States: queued, processing, completed, failed

### ✅ Documented Components

- **Authentication**: Bearer token (API Key)
- **Request Schemas**: All accepted formats
- **Response Schemas**: All possible status codes
- **Examples**: Real use cases and edge cases
- **Error Responses**: 401, 403, 404, 503
- **Webhook Payload**: Complete format with headers

### ✅ Additional Resources

- Detailed descriptions for each field
- Interactive examples (test directly in browser)
- Schema validation
- Enums for fixed values
- Formats (uuid, date-time, uri)

---

## How to Test in the UI

### 1. Obtain API Key

```
1. Login to admin panel: http://localhost:3000/admin
2. Projects → Select project → API Keys
3. Copy API key
```

### 2. Authenticate in Swagger UI

```
1. Access http://localhost:3000/api-docs
2. Click "Authorize" button (padlock)
3. Enter: Bearer YOUR_API_KEY
4. Click "Authorize" and "Close"
```

### 3. Test Endpoints

```
1. Expand endpoint (e.g., POST /api/v1/semantic_search)
2. Click "Try it out"
3. Modify request body (or use example)
4. Click "Execute"
5. View response (status code, body, headers)
```

---

## Documentation Structure

```yaml
swagger/
└── v1/
    └── swagger.yaml         # Complete OpenAPI 3.0 spec

config/initializers/
├── rswag_api.rb            # API configuration
└── rswag_ui.rb             # UI configuration
```

---

## Usage Examples

### Synchronous Request

```bash
curl -X POST "http://localhost:3000/api/v1/semantic_search" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "items": [
      {
        "question": "Was brauchst du?",
        "answers": ["Fenster einbauen"]
      }
    ]
  }'
```

### Asynchronous Request

```bash
curl -X POST "http://localhost:3000/api/v1/semantic_search?async=true" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "items": [
      {
        "question": "Was brauchst du?",
        "answers": ["Fenster einbauen", "WLAN einrichten"]
      }
    ]
  }'

# Response:
# {
#   "job_id": "550e8400-...",
#   "status": "queued",
#   "status_url": "http://localhost:3000/api/v1/jobs/550e8400-..."
# }
```

### Check Job Status

```bash
curl "http://localhost:3000/api/v1/jobs/550e8400-..." \
  -H "Authorization: Bearer YOUR_API_KEY"
```

---

## Schema Validation

All requests and responses have validated schemas:

```yaml
# Request Schema
SemanticSearchMultipleItems:
  type: object
  required:
    - items
  properties:
    items:
      type: array
      minItems: 1
      items:
        type: object
        required:
          - question
        properties:
          question:
            type: string
          answers:
            type: array
            items:
              type: string

# Response Schema
SyncResponse:
  type: object
  properties:
    results:
      type: array
      items:
        type: object
        properties:
          sector_name:
            type: string
          confidence:
            type: number
            format: float
          match:
            oneOf:
              - $ref: '#/components/schemas/IndustryMatch'
              - type: "null"
```

---

## Webhook Documentation

Documentation includes complete webhook payload format:

```yaml
WebhookPayload:
  type: object
  description: |
    Payload sent via POST to webhook_url when job completes.
    
    Headers included:
    - Content-Type: application/json
    - X-Webhook-Signature: HMAC SHA256 of payload
    - X-Job-ID: job_id
    - X-Project-ID: project_id
  properties:
    job_id:
      type: string
      format: uuid
    status:
      type: string
      enum: [completed, failed]
    result:
      $ref: '#/components/schemas/SyncResponse'
    # ... other fields
```

---

## Export Documentation

### JSON Format

```bash
# Access YAML directly
curl http://localhost:3000/api-docs/v1/swagger.yaml
```

### Use in External Tools

The `swagger.yaml` file can be imported into:

- **Postman**: Import → OpenAPI 3.0
- **Insomnia**: Import Data → From URL
- **Swagger Editor**: https://editor.swagger.io
- **API Clients**: Any tool supporting OpenAPI 3.0

---

## Customization

### Add New Endpoint

1. Edit `swagger/v1/swagger.yaml`
2. Add path and schema
3. Refresh Swagger UI

Example:

```yaml
paths:
  /api/v1/new_endpoint:
    post:
      summary: New Endpoint
      tags:
        - NewFeature
      requestBody:
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/NewSchema'
      responses:
        '200':
          description: Success
```

### Add New Schema

```yaml
components:
  schemas:
    NewSchema:
      type: object
      required:
        - field1
      properties:
        field1:
          type: string
          description: Required field
          example: "value"
```

---

## Production Considerations

### Security

```yaml
# Optional: Protect Swagger UI with basic auth
# config/initializers/rswag_ui.rb

Rswag::Ui.configure do |c|
  c.basic_auth_enabled = true
  c.basic_auth_credentials 'admin', 'secure_password'
end
```

### Performance

- Swagger UI loads complete spec in browser
- For very large specs (>100 endpoints), consider splitting by modules
- Cache YAML in production

### Hosting

```yaml
# Update servers in swagger.yaml for production
servers:
  - url: https://api.production.com
    description: Production server
  - url: https://api.staging.com
    description: Staging server
  - url: http://localhost:3000
    description: Development server
```

---

## Troubleshooting

### Swagger UI doesn't load

```bash
# Check routes
rails routes | grep swagger

# Should show:
# /api-docs  Rswag::Ui::Engine
```

### Error "Unable to render this definition"

```bash
# Validate YAML syntax
ruby -ryaml -e "YAML.load_file('swagger/v1/swagger.yaml')"

# Or use online validator
# https://apitools.dev/swagger-parser/online/
```

### Changes don't appear

```bash
# Clear cache and restart
rm -rf tmp/cache
rails restart
```

---

## Resources

- **OpenAPI 3.0 Spec**: https://swagger.io/specification/
- **Swagger Editor**: https://editor.swagger.io
- **Rswag Gem**: https://github.com/rswag/rswag
- **Best Practices**: https://swagger.io/docs/specification/basic-structure/

---

## Future Enhancements

- [ ] Add code examples in multiple languages
- [ ] Document rate limiting headers
- [ ] Add webhook signature verification examples
- [ ] Document pagination (if implemented)
- [ ] Add versioning strategy (v2, v3, etc.)
- [ ] Mock server for testing
- [ ] Auto-generated client SDKs

---

## Support

For questions about documentation or API:
- Email: support@sector-classifier.com
- Docs: http://localhost:3000/api-docs
- Source: `/swagger/v1/swagger.yaml`
