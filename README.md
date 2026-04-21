# aws-enterprise-serverless-platform

Plataforma empresarial serverless en AWS para recibir, validar, procesar y auditar documentos o eventos de negocio de forma segura, escalable y observable.

## Resumen ejecutivo

Este proyecto demuestra cómo diseñar una plataforma de ingestión y procesamiento orientada a empresas sin recurrir a infraestructura pesada ni componentes innecesarios. La solución usa servicios administrados de AWS y Terraform para ofrecer:

- recepción segura de solicitudes y eventos
- desacoplamiento mediante colas
- procesamiento elástico
- persistencia de estado auditable
- notificaciones de resultado
- métricas, logs y alarmas útiles para operación real

El foco no es un laboratorio académico. El repositorio está planteado como un artefacto público de portafolio para un arquitecto cloud senior: modular, reusable, documentado y listo para ser adaptado a un entorno corporativo.

## Problema de negocio

Muchas organizaciones necesitan una plataforma transversal para procesar documentos o eventos internos y externos: facturas, órdenes de compra, archivos regulatorios, eventos de clientes, lotes operativos o mensajes de integración. En estos casos suelen aparecer los mismos retos:

- entrada heterogénea y potencialmente no confiable
- necesidad de trazabilidad por ejecución
- crecimiento impredecible de volumen
- presión por costos bajos en cargas intermitentes
- cumplimiento básico de seguridad y cifrado
- capacidad de auditoría y operación diaria

Este proyecto resuelve ese escenario con un patrón moderno basado en `API Gateway + Lambda + SQS + DynamoDB + S3 + SNS`.

## Arquitectura propuesta

```mermaid
flowchart LR
    client["Internal or External Client"] --> waf["AWS WAF"]
    waf --> apigw["Amazon API Gateway"]
    apigw --> intake["Lambda Intake"]
    apigw --> status["Lambda Status"]
    intake --> ddb["DynamoDB Metadata"]
    intake --> sqs["SQS FIFO"]
    sqs --> processor["Lambda Processor"]
    sqs --> dlq["DLQ"]
    processor --> s3["S3 Results"]
    processor --> sns["SNS Notifications"]
    processor --> ddb
    intake --> cw["CloudWatch"]
    processor --> cw
    status --> ddb
    kms["KMS"] --> s3
    kms --> ddb
    kms --> sqs
    kms --> sns
```

Imagen exportada: [architecture.svg](diagrams/architecture.svg)

Diagramas fuente:

- [architecture.mmd](diagrams/architecture.mmd)
- [sequence.mmd](diagrams/sequence.mmd)

## Justificación técnica

### Por qué serverless

- minimiza operación y mantenimiento
- escala automáticamente con cargas variables
- acelera entrega y reduce costo en ambientes no productivos
- encaja muy bien con integración orientada a eventos

### Por qué no contenedores en esta versión

Para este caso no existe necesidad clara de procesos largos, runtimes especiales ni control granular de host. Contenedores serían válidos en escenarios con dependencias pesadas, jobs prolongados o requisitos de aislamiento distintos, pero aquí añadirían complejidad sin mejorar el resultado.

### Patrones aplicados

- desacoplamiento con `SQS`
- publicación de eventos de salida con `SNS`
- idempotencia basada en `idempotency_key`
- observabilidad con logs estructurados y métricas embebidas
- DLQ para fallos persistentes
- cifrado end-to-end con `KMS`

## Servicios AWS usados

- `Amazon API Gateway`
- `AWS Lambda`
- `Amazon S3`
- `Amazon DynamoDB`
- `Amazon SQS`
- `Amazon SNS`
- `Amazon CloudWatch`
- `AWS IAM`
- `AWS KMS`
- `AWS Systems Manager Parameter Store`
- `AWS WAF`

## Flujo end-to-end

1. El cliente envía una solicitud `POST /ingest`.
2. `AWS WAF` inspecciona el tráfico y `API Gateway` enruta la petición.
3. `Lambda Intake` valida la entrada, crea el registro de ejecución en `DynamoDB` y publica un mensaje en `SQS FIFO`.
4. `Lambda Processor` consume el mensaje, ejecuta validaciones y procesa el caso.
5. Si el caso es válido, guarda el resultado en `S3`, actualiza `DynamoDB` a `COMPLETED` y publica un evento en `SNS`.
6. Si el caso es inválido, actualiza `DynamoDB` a `FAILED` y notifica por `SNS`.
7. Los errores transitorios se reintentan automáticamente; los persistentes terminan en `DLQ`.
8. `CloudWatch` centraliza logs, métricas, dashboard y alarmas.

## Estructura del repositorio

```text
/
├── README.md
├── Makefile
├── .gitignore
├── .pre-commit-config.yaml
├── docs/
├── diagrams/
├── terraform/
│   ├── backend.hcl.example
│   ├── modules/
│   └── environments/
├── app/
│   ├── src/
│   ├── tests/
│   └── events/
└── .github/workflows/
```

## Aplicación de ejemplo

La implementación mínima funcional incluye tres Lambdas en Python:

- `handlers.intake`: recibe la solicitud, aplica idempotencia, persiste metadatos y encola trabajo
- `handlers.processor`: procesa mensajes de `SQS`, valida reglas básicas, escribe resultados y publica estados
- `handlers.status`: expone la consulta del estado por `execution_id`

Escenarios incluidos:

- ruta feliz: [app/events/happy-path.json](app/events/happy-path.json)
- ruta de error: [app/events/error-path.json](app/events/error-path.json)

## Prerrequisitos

- `Python 3.11`
- `Terraform >= 1.7`
- credenciales AWS con permisos para crear los recursos definidos
- opcional: `pre-commit`

## Cómo desplegar

### 1. Instalar dependencias locales

```bash
python -m pip install --upgrade pip
pip install -r app/requirements-dev.txt
```

### 2. Validar código y pruebas

```bash
make lint
make test
```

### 3. Inicializar Terraform

```bash
terraform -chdir=terraform/environments/dev init
```

Con backend remoto:

```bash
terraform -chdir=terraform/environments/dev init -backend-config=../../backend.hcl.example
```

### 4. Revisar plan

```bash
terraform -chdir=terraform/environments/dev plan -var-file=dev.tfvars
```

### 5. Aplicar

```bash
terraform -chdir=terraform/environments/dev apply -var-file=dev.tfvars
```

Repetir el mismo patrón para `stage` y `prod`.

## Cómo destruir

```bash
terraform -chdir=terraform/environments/dev destroy -var-file=dev.tfvars
```

## Cómo probar

### Pruebas unitarias

```bash
pytest -q
```

### Prueba funcional de ingestión

Reemplaza `API_ENDPOINT` por el output de Terraform:

```bash
curl -X POST "$API_ENDPOINT/ingest" \
  -H "Content-Type: application/json" \
  -d @app/events/happy-path.json
```

La respuesta esperada es `202 Accepted` con un `execution_id`.

### Consultar estado

```bash
curl "$API_ENDPOINT/executions/<execution_id>"
```

### Ruta de error

```bash
curl -X POST "$API_ENDPOINT/ingest" \
  -H "Content-Type: application/json" \
  -d @app/events/error-path.json
```

La ejecución debe terminar en `FAILED` y publicar una notificación con la causa.

## Escenarios de uso

- procesamiento de facturas o órdenes de compra
- recepción de eventos de clientes o integraciones B2B
- validación y normalización de archivos previos a un core system
- orquestación de cargas livianas con trazabilidad completa

## Terraform

### Diseño modular

- `modules/kms`: clave KMS y alias
- `modules/s3`: buckets de entrada y resultados
- `modules/dynamodb`: tabla de metadatos
- `modules/sqs`: cola principal y DLQ
- `modules/sns`: tópico de notificaciones
- `modules/iam`: roles y políticas de mínimo privilegio
- `modules/lambda`: empaquetado y despliegue de funciones
- `modules/api_gateway`: API HTTP, rutas, logs y WAF
- `modules/monitoring`: dashboard y alarmas
- `modules/platform`: composición de la plataforma completa

### Ambientes

- `terraform/environments/dev`
- `terraform/environments/stage`
- `terraform/environments/prod`

Cada ambiente tiene variables y `tfvars` propios para facilitar separación y promoción controlada.

## CI/CD

Se incluyen workflows de GitHub Actions para:

- `terraform fmt`
- `terraform validate`
- lint con `ruff`
- tipado con `mypy`
- unit tests con `pytest`
- security checks básicos con `bandit` y `trivy`
- `terraform plan` automático en pull requests

La estrategia evita despliegues inseguros por defecto. Para habilitar despliegue seguro se recomienda:

- GitHub Environments por ambiente
- aprobación manual en `stage` y `prod`
- OIDC con `aws-actions/configure-aws-credentials`
- permisos mínimos por environment

## Seguridad

- cifrado en reposo con `KMS`
- HTTPS en tránsito
- `IAM` de mínimo privilegio por Lambda
- `WAF` en la API pública
- `S3 Block Public Access`
- sin secretos hardcodeados
- Parameter Store para configuración operativa
- DLQ para aislamiento y triage de fallos

Más detalle en [docs/security.md](docs/security.md).

## Observabilidad

- logs estructurados JSON en Lambda
- access logs en API Gateway
- métricas embebidas por tipo de resultado
- alarmas de errores Lambda, aging de cola y mensajes en DLQ
- dashboard CloudWatch para operación

Más detalle en [docs/operations.md](docs/operations.md).

## Costos estimados

Es una arquitectura con buen perfil de costo para cargas variables. En volúmenes moderados, el gasto suele estar dominado por `WAF` y `CloudWatch` más que por compute puro.

Ver [docs/cost-estimation.md](docs/cost-estimation.md).

## Disaster recovery básico

- `DynamoDB PITR`
- `S3 Versioning`
- infraestructura reproducible con Terraform
- reintentos y `DLQ`

Ver [docs/disaster-recovery.md](docs/disaster-recovery.md).

## Qué es demostrativo y qué está listo para producción con ajustes menores

### Listo para adaptar con cambios menores

- estructura modular de Terraform
- separación por ambientes
- políticas de IAM por rol
- pipeline de calidad y validación
- trazabilidad básica y alarmas

### Demostrativo

- validación de negocio simple
- notificaciones SNS sin suscriptores definidos
- catálogo de tipos documentales estático
- sin authorizer ni identidad empresarial conectada

## Mejoras futuras

- authorizer JWT o integración con Cognito/IdP corporativo
- antivirus o inspección documental
- Step Functions para flujos más complejos
- EventBridge para distribución de eventos empresariales
- replicación multi-región
- dashboards ejecutivos por tenant o dominio

## Lecciones aprendidas

- una buena arquitectura empresarial no necesita complejidad innecesaria para verse senior
- desacoplar temprano mejora resiliencia, observabilidad y capacidad de evolución
- seguridad útil y costo controlado pueden convivir si se eligen servicios administrados correctamente

## Roadmap

1. Añadir autenticación y autorización por tenant.
2. Incorporar replay desde DLQ con workflow seguro.
3. Integrar firma de eventos y validación de esquemas.
4. Habilitar despliegue promovido `dev -> stage -> prod`.
5. Extender DR a estrategia multi-región.

## Documentación complementaria

- [docs/architecture.md](docs/architecture.md)
- [docs/decisions.md](docs/decisions.md)
- [docs/security.md](docs/security.md)
- [docs/operations.md](docs/operations.md)
- [docs/cost-estimation.md](docs/cost-estimation.md)
- [docs/disaster-recovery.md](docs/disaster-recovery.md)
