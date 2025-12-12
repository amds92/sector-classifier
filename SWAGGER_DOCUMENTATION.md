# API Documentation - Swagger/OpenAPI

## Overview

Documentação completa e interativa da API usando Swagger UI (OpenAPI 3.0).

---

## Acesso à Documentação

### Development

```bash
# Start server
rails s

# Aceder Swagger UI
http://localhost:3000/api-docs
```

### Production

```
https://your-domain.com/api-docs
```

---

## O que está Documentado

### ✅ Endpoints Completos

1. **Health Check** (`GET /api/v1/health`)
   - Verificação de disponibilidade da API

2. **Semantic Search** (`POST /api/v1/semantic_search`)
   - Modo síncrono (resposta imediata)
   - Modo assíncrono (`?async=true`)
   - Múltiplos exemplos de request/response
   - Schemas detalhados

3. **Job Status** (`GET /api/v1/jobs/:job_id`)
   - Verificar status de jobs assíncronos
   - Obter resultados quando completo
   - Estados: queued, processing, completed, failed

### ✅ Componentes Documentados

- **Authentication**: Bearer token (API Key)
- **Request Schemas**: Todos os formatos aceites
- **Response Schemas**: Todos os status codes possíveis
- **Examples**: Casos de uso reais e edge cases
- **Error Responses**: 401, 403, 404, 503
- **Webhook Payload**: Formato completo com headers

### ✅ Recursos Adicionais

- Descrições detalhadas de cada campo
- Exemplos interativos (pode testar direto no browser)
- Validação de schemas
- Enums para valores fixos
- Formatos (uuid, date-time, uri)

---

## Como Testar na UI

### 1. Obter API Key

```
1. Login no admin panel: http://localhost:3000/admin
2. Projects → Select project → API Keys
3. Copy API key
```

### 2. Autenticar no Swagger UI

```
1. Aceder http://localhost:3000/api-docs
2. Click no botão "Authorize" (cadeado)
3. Inserir: Bearer YOUR_API_KEY
4. Click "Authorize" e "Close"
```

### 3. Testar Endpoints

```
1. Expandir endpoint (ex: POST /api/v1/semantic_search)
2. Click "Try it out"
3. Modificar request body (ou usar exemplo)
4. Click "Execute"
5. Ver response (status code, body, headers)
```

---

## Estrutura da Documentação

```yaml
swagger/
└── v1/
    └── swagger.yaml         # Spec OpenAPI 3.0 completa

config/initializers/
├── rswag_api.rb            # Configuração API
└── rswag_ui.rb             # Configuração UI
```

---

## Exemplos de Uso

### Sync Request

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

### Async Request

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

Todos os requests e responses têm schemas validados:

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

A documentação inclui o formato completo do webhook payload:

```yaml
WebhookPayload:
  type: object
  description: |
    Payload enviado via POST para webhook_url quando job completa.
    
    Headers incluídos:
    - Content-Type: application/json
    - X-Webhook-Signature: HMAC SHA256 do payload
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
    # ... outros campos
```

---

## Exportar Documentação

### JSON Format

```bash
# Aceder diretamente ao JSON
curl http://localhost:3000/api-docs/v1/swagger.yaml
```

### Usar em Ferramentas Externas

O arquivo `swagger.yaml` pode ser importado em:

- **Postman**: Import → OpenAPI 3.0
- **Insomnia**: Import Data → From URL
- **Swagger Editor**: https://editor.swagger.io
- **API Clients**: Qualquer tool que suporte OpenAPI 3.0

---

## Customização

### Adicionar Novo Endpoint

1. Editar `swagger/v1/swagger.yaml`
2. Adicionar path e schema
3. Refresh Swagger UI

Exemplo:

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

### Adicionar Novo Schema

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
          description: Campo obrigatório
          example: "valor"
```

---

## Production Considerations

### Security

```yaml
# Opcional: Proteger Swagger UI com autenticação básica
# config/initializers/rswag_ui.rb

Rswag::Ui.configure do |c|
  c.basic_auth_enabled = true
  c.basic_auth_credentials 'admin', 'secure_password'
end
```

### Performance

- Swagger UI carrega spec completa no browser
- Para specs muito grandes (>100 endpoints), considerar split por módulos
- Cache do YAML em produção

### Hosting

```yaml
# Update servers em swagger.yaml para produção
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

### Swagger UI não carrega

```bash
# Check routes
rails routes | grep swagger

# Should show:
# /api-docs  Rswag::Ui::Engine
```

### Erro "Unable to render this definition"

```bash
# Validar YAML syntax
ruby -ryaml -e "YAML.load_file('swagger/v1/swagger.yaml')"

# Ou usar online validator
# https://apitools.dev/swagger-parser/online/
```

### Mudanças não aparecem

```bash
# Clear cache e restart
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

- [ ] Adicionar exemplos de código em múltiplas linguagens
- [ ] Documentar rate limiting headers
- [ ] Adicionar webhook signature verification examples
- [ ] Documentar pagination (se implementado)
- [ ] Adicionar versioning strategy (v2, v3, etc.)
- [ ] Mock server para testes
- [ ] Auto-generated client SDKs

---

## Support

Para questões sobre a documentação ou API:
- Email: support@sector-classifier.com
- Docs: http://localhost:3000/api-docs
- Source: `/swagger/v1/swagger.yaml`
