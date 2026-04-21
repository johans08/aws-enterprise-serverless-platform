# Estimación de costos

## Supuestos

Estimación orientativa para una carga moderada en `us-east-1`:

- 200,000 solicitudes API/mes
- 200,000 ejecuciones Lambda intake/status combinadas
- 200,000 mensajes en SQS
- 200,000 procesamientos Lambda de 512 MB y 1 segundo
- 200 GB almacenados entre S3 y DynamoDB muy por debajo del tier alto

## Orden de magnitud mensual

- `API Gateway HTTP API`: bajo, típicamente pocos dólares para este volumen.
- `Lambda`: bajo a medio; el costo depende de duración real y memoria.
- `SQS + SNS`: muy bajo para cientos de miles de eventos.
- `DynamoDB PAY_PER_REQUEST`: bajo para patrones intermitentes.
- `S3`: muy bajo mientras el volumen documental sea moderado.
- `CloudWatch`: puede crecer más rápido que compute si se generan logs excesivos.
- `WAF`: costo fijo + por requests inspeccionados; justificarlo por exposición pública.

## Conclusión

Para un portafolio técnico, esta arquitectura demuestra buen equilibrio entre costo, resiliencia y velocidad. El costo total mensual para una carga moderada suele mantenerse razonable, con `CloudWatch` y `WAF` como componentes que requieren mayor vigilancia.

## Palancas de optimización

- Reducir volumen de logs no esenciales.
- Ajustar memoria y timeout de Lambda según profiling.
- Aplicar lifecycle a S3 y políticas de archivado.
- Evaluar `SQS Standard` si el orden estricto deja de ser requisito.
- Separar ambientes productivos de sandbox para no sobreprovisionar seguridad donde no agrega valor.

