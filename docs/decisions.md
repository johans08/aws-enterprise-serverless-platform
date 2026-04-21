# Decisiones arquitectónicas

## Serverless vs contenedores

Se eligió una plataforma mayoritariamente serverless porque este caso presenta picos variables, integración intensiva con eventos y requisitos fuertes de time-to-market y bajo esfuerzo operativo.

### Por qué serverless

- Reduce operaciones de base: no hay que administrar nodos, clústeres ni autoscaling groups.
- Ajusta costo al uso real, especialmente valioso en ambientes `dev` y `stage`.
- Integra de forma nativa con `SQS`, `SNS`, `S3`, `CloudWatch` y `IAM`.
- Mejora el discurso de portafolio para un arquitecto cloud orientado a modernización empresarial.

### Cuándo migraría a contenedores

- Procesos largos o de alto consumo de CPU/memoria no compatibles con límites de Lambda.
- Dependencias binarias pesadas o runtimes no soportados.
- Necesidad de sesiones persistentes o procesamiento streaming continuo.

## Desacoplamiento

- `API Gateway` desacopla consumidores externos de la lógica interna.
- `SQS FIFO` desacopla ingestión y procesamiento, permite absorber ráfagas y aísla fallos.
- `SNS` desacopla la publicación de estados respecto de los suscriptores.

## Idempotencia

- La plataforma acepta `idempotency_key` del cliente.
- Si no viene informada, se genera un `execution_id`.
- Antes de crear un registro nuevo, `Lambda Intake` revisa si ya existe un `pk` equivalente en `DynamoDB`.

## Errores y reintentos

- Errores de validación de negocio se marcan como `FAILED` sin reintentos infinitos.
- Errores transitorios no controlados se delegan a la semántica de reintentos de `Lambda + SQS`.
- `DLQ` captura mensajes que exceden `maxReceiveCount=3`.

## Observabilidad

- Logs estructurados JSON.
- Métricas embebidas para aceptados, completados y fallidos.
- Alarmas sobre errores de Lambda, edad de la cola y mensajes visibles en DLQ.
- Dashboard CloudWatch para operación diaria.

## VPC

No se usa VPC por defecto porque en este caso no aporta un beneficio claro. Introducir VPC incrementaría complejidad, ENIs, cold starts y costos operativos sin un requisito actual de acceso privado a bases de datos, sistemas legacy o endpoints internos. Si el negocio exigiera integración con sistemas privados, se evaluaría VPC con endpoints privados y diseño de egress controlado.

## Trade-offs principales

- `SQS FIFO` aporta orden e idempotencia mejorada, pero sacrifica throughput frente a cola estándar.
- `DynamoDB PAY_PER_REQUEST` simplifica operación, aunque para cargas extremadamente previsibles `provisioned + autoscaling` podría ser más barato.
- `HTTP API` reduce costo y latencia frente a REST API, pero ofrece menos features avanzadas; en este caso es suficiente.

