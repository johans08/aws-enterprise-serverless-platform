# Draft PR

## Title

`feat: publish aws-enterprise-serverless-platform portfolio project`

## Body

## Summary

This PR introduces `aws-enterprise-serverless-platform`, a public portfolio project that demonstrates how to design and implement a realistic AWS enterprise ingestion platform using a serverless-first architecture.

The repository is structured to look and behave like a senior-level cloud architecture deliverable rather than a tutorial. It includes modular Terraform, a functional Python sample application, operational documentation, architecture diagrams, security controls, and CI validation workflows.

## Why this project matters

Many organizations need a shared platform to ingest documents or business events securely, process them asynchronously, persist metadata for traceability, and expose status to upstream and downstream systems. This PR models that pattern with managed AWS services and a cost-aware, operations-friendly design.

## What was added

- professional project documentation and architecture rationale
- reusable Terraform modules for core AWS services
- isolated `dev`, `stage`, and `prod` environments
- Lambda-based sample workflow for intake, processing, and status lookup
- SQS decoupling with DLQ handling
- DynamoDB metadata persistence and auditability
- S3 storage for inbound payload traceability and processing results
- SNS notifications for execution outcomes
- KMS encryption and SSM Parameter Store configuration pattern
- CloudWatch dashboard and alarms
- GitHub Actions for linting, tests, security checks, and Terraform validation/plan

## Validation performed

- `python -m pytest -q`
- `python -m ruff check app`
- `python -m mypy app/src`
- `python -m bandit -r app/src -q`

## Follow-up recommendations

- connect the repository to GitHub Environments with manual approval gates
- add OIDC-based AWS authentication for safe plans and controlled applies
- define production subscribers for SNS notifications
- add authentication/authorization at the API layer for tenant-aware access

