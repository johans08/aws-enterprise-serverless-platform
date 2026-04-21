# Disaster Recovery

## Objetivo

Mantener continuidad básica del servicio y recuperación razonable ante fallos lógicos, operativos o regionales parciales.

## Estrategia base

- `Terraform` permite reconstruir la plataforma rápidamente.
- `DynamoDB Point-in-Time Recovery` habilita restauración de metadatos.
- `S3 Versioning` protege contra borrados o sobrescrituras accidentales.
- `SQS DLQ` evita pérdida silenciosa de mensajes.
- La arquitectura stateless basada en Lambda acelera la recuperación.

## RTO y RPO objetivo

- `RTO`: 2 a 4 horas para reconstrucción parcial en la misma región.
- `RPO`: minutos para metadatos gracias a PITR y versionado.

## Escenario regional

Este repositorio implementa DR básico, no multi-región activa-activa. Para un siguiente nivel:

- replicación de buckets S3
- tablas DynamoDB globales
- despliegue duplicado vía Terraform en región secundaria
- failover DNS o API gestionado

## Procedimiento resumido

1. Confirmar alcance del incidente.
2. Restaurar datos necesarios:
   - DynamoDB desde PITR
   - objetos S3 desde versionado
3. Reaplicar infraestructura con Terraform.
4. Validar salud con smoke tests y dashboard.
5. Reinyectar mensajes recuperables desde DLQ.

