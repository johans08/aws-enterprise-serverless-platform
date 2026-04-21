# Operaciones

## Runbook operativo

### Verificar salud general

1. Revisar el dashboard de CloudWatch creado por Terraform.
2. Confirmar que no existan alarmas activas de:
   - errores del processor
   - antigüedad de la cola
   - mensajes en DLQ
3. Consultar un `execution_id` vía API o directamente en DynamoDB.

### Diagnóstico de errores funcionales

1. Buscar el `execution_id` en CloudWatch Logs.
2. Revisar la causa publicada por `Lambda Processor`.
3. Verificar si el registro quedó en `FAILED` o fue desviado a `DLQ`.

### Reproceso

Para reprocesar manualmente un mensaje fallido:

1. Extraer el payload desde la `DLQ`.
2. Corregir la causa raíz.
3. Reinyectar el mensaje en la cola principal o repetir `POST /ingest` usando un nuevo `idempotency_key`.

## Métricas recomendadas

- `IntakeAccepted`
- `ExecutionCompleted`
- `ExecutionFailed`
- `AWS/Lambda Errors`
- `AWS/SQS ApproximateAgeOfOldestMessage`
- `AWS/SQS ApproximateNumberOfMessagesVisible` en DLQ

## Despliegue seguro

- `dev` se usa para desarrollo y validación rápida.
- `stage` para pruebas integradas y smoke tests.
- `prod` debe protegerse con GitHub Environments, aprobaciones manuales y credenciales OIDC de solo despliegue.

## Logs y retención

- Grupos de logs de Lambda y API Gateway con retención de 30 días.
- Para cumplimiento más estricto, aumentar retención y exportar a S3 centralizado o SIEM corporativo.

