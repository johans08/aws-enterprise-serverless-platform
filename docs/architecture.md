# Arquitectura

## Visión general

`aws-enterprise-serverless-platform` implementa una plataforma empresarial para ingestión y procesamiento de documentos o eventos de negocio con foco en seguridad, auditabilidad y elasticidad operacional. El diseño prioriza servicios administrados de AWS para reducir carga operativa y acelerar el tiempo de entrega sin sacrificar controles empresariales.

La entrada principal es `API Gateway`, protegido por `AWS WAF`, con dos operaciones:

- `POST /ingest` registra una ejecución, aplica idempotencia y coloca el trabajo en `SQS FIFO`.
- `GET /executions/{execution_id}` permite consultar el estado operativo y la trazabilidad.

## Componentes

- `API Gateway HTTP API`: front door pública con throttling, access logs y superficie controlada.
- `AWS WAF`: capa de protección ante patrones comunes, payloads maliciosos y abuso por tasa.
- `Lambda Intake`: valida la solicitud, crea metadatos iniciales en `DynamoDB` y desacopla el procesamiento enviando un mensaje a `SQS`.
- `SQS FIFO + DLQ`: buffer de desacoplamiento, control de orden por tenant y aislamiento de fallos.
- `Lambda Processor`: ejecuta validaciones de negocio, normaliza el resultado, almacena salida en `S3` y actualiza el estado.
- `DynamoDB`: repositorio de estado y metadatos transaccionales para auditoría y consulta rápida.
- `S3`: buckets separados para insumos y resultados, con versionado y cifrado KMS.
- `SNS`: notificaciones de éxito o error hacia sistemas downstream, correo, ChatOps o integraciones internas.
- `CloudWatch`: logs estructurados, métricas embebidas, dashboard y alarmas operativas.
- `KMS`: cifrado administrado por cliente para datos en reposo.
- `SSM Parameter Store`: configuración operativa sensible o cambiante sin hardcodear.

## Flujo end-to-end

1. Un cliente interno o externo llama `POST /ingest` con metadatos del documento o evento.
2. `AWS WAF` filtra tráfico anómalo y `API Gateway` enruta la solicitud.
3. `Lambda Intake` genera o reutiliza `execution_id`, persiste el estado `RECEIVED` y publica el mensaje en `SQS FIFO`.
4. `Lambda Processor` consume desde la cola, mueve el estado a `PROCESSING` y ejecuta validaciones.
5. Si el payload es válido, el resultado normalizado se guarda en `S3`, `DynamoDB` cambia a `COMPLETED` y se publica un evento en `SNS`.
6. Si el payload es inválido, `DynamoDB` pasa a `FAILED` y `SNS` publica la causa.
7. Errores no controlados usan reintentos automáticos de `Lambda + SQS`; si el problema persiste, el mensaje termina en la `DLQ`.
8. Operación y soporte consultan `CloudWatch`, `DynamoDB` y la `DLQ` para diagnóstico y auditoría.

## Escalabilidad

- `Lambda`, `SQS`, `SNS` y `API Gateway` escalan elásticamente sin capacidad fija.
- `DynamoDB` usa `PAY_PER_REQUEST`, útil cuando la demanda es variable o impredecible.
- `SQS FIFO` permite preservar orden por `tenant_id` cuando el negocio lo requiere; si el throughput creciera más allá de la necesidad de orden estricto, podría migrarse a una cola estándar con particionamiento adicional.

## Diseño de seguridad

- Cifrado en reposo con `KMS` para S3, SQS, SNS, SSM y DynamoDB.
- IAM de mínimo privilegio por Lambda.
- Sin secretos hardcodeados; configuración operacional en Parameter Store.
- Buckets S3 bloqueados al acceso público.
- Capa WAF y throttling en API Gateway para reducir abuso.

## Diagrama principal

Ver [architecture.mmd](../diagrams/architecture.mmd) y [architecture.svg](../diagrams/architecture.svg).

