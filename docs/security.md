# Seguridad

## Controles implementados

- `AWS WAF` delante de la API pública con reglas administradas y rate limiting.
- Cifrado en reposo con `AWS KMS` en S3, SQS, SNS, DynamoDB y SSM Parameter Store.
- Cifrado en tránsito usando HTTPS gestionado por `API Gateway`.
- `IAM` de mínimo privilegio por función Lambda.
- `S3 Block Public Access` habilitado en todos los buckets.
- Ausencia de secretos hardcodeados en código o Terraform.

## IAM por rol

### Intake Lambda

- `dynamodb:GetItem`, `dynamodb:PutItem`
- `sqs:SendMessage`
- `kms:Decrypt`, `kms:Encrypt`, `kms:GenerateDataKey`

### Status Lambda

- `dynamodb:GetItem`

### Processor Lambda

- `dynamodb:GetItem`, `dynamodb:UpdateItem`
- `sqs:ReceiveMessage`, `sqs:DeleteMessage`, `sqs:GetQueueAttributes`, `sqs:ChangeMessageVisibility`
- `s3:PutObject`
- `sns:Publish`
- `kms:*` acotado al uso criptográfico necesario

## Hardening recomendado para producción

- Restringir `API Gateway` con authorizer JWT u OIDC si la plataforma es consumida por clientes identificados.
- Agregar políticas de bucket más restrictivas con `aws:PrincipalArn`, `aws:SourceVpce` o `aws:SourceArn` según la topología.
- Usar `AWS Config`, `Security Hub` y `GuardDuty` como capas adicionales.
- Añadir firmas digitales, antivirus o inspección de contenido si la carga real es de documentos binarios.
- Separar tópicos de negocio y tópicos de alertas operativas.

## Gestión de configuración

`SSM Parameter Store` almacena configuraciones operativas como catálogo de tipos documentales permitidos. Esto permite cambiar comportamiento sin introducir secretos en el código.

