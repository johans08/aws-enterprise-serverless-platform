## Summary

- introduce `aws-enterprise-serverless-platform` as a public AWS architecture portfolio project
- add modular Terraform for a secure serverless ingestion and processing platform
- add Python Lambda sample application, tests, diagrams, and operational documentation

## What This PR Includes

- API Gateway + WAF ingress pattern
- Lambda intake, processor, and status handlers
- S3, DynamoDB, SQS FIFO + DLQ, SNS, KMS, SSM Parameter Store, CloudWatch
- reusable Terraform modules and `dev` / `stage` / `prod` environments
- GitHub Actions for quality checks and Terraform validation/plan
- documentation covering architecture, security, operations, cost, and disaster recovery

## Validation

- `python -m pytest -q`
- `python -m ruff check app`
- `python -m mypy app/src`
- `python -m bandit -r app/src -q`

## Notes

- Terraform execution was prepared but not applied from this workstation
- remote state is documented through `terraform/backend.hcl.example`
- secure deployment should be enabled through GitHub Environments and OIDC

