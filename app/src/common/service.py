"""Business service for the serverless workflow."""

from __future__ import annotations

import hashlib
import json
from typing import Any
from uuid import uuid4

import boto3

from common.config import Settings
from common.observability import log, metric
from common.repository import create_record, get_record, update_record, utc_now


class PlatformService:
    def __init__(self, settings: Settings) -> None:
        dynamodb = boto3.resource("dynamodb")
        self._table = dynamodb.Table(settings.metadata_table_name)
        self._queue = boto3.client("sqs")
        self._s3 = boto3.client("s3")
        self._sns = boto3.client("sns")
        self._ssm = boto3.client("ssm")
        self._settings = settings

    def register_execution(self, payload: dict[str, Any]) -> dict[str, Any]:
        execution_id = payload.get("idempotency_key") or str(uuid4())
        record = get_record(self._table, execution_id)
        if record:
            log("idempotent intake hit", execution_id=execution_id, status=record["status"])
            return record

        checksum = hashlib.sha256(json.dumps(payload, sort_keys=True).encode("utf-8")).hexdigest()
        metadata = {
            "pk": execution_id,
            "sk": "METADATA",
            "tenant_id": payload["tenant_id"],
            "source_system": payload["source_system"],
            "document_type": payload["document_type"],
            "status": "RECEIVED",
            "checksum": checksum,
            "created_at": utc_now(),
            "updated_at": utc_now(),
            "submitted_by": payload["submitted_by"],
            "object_key": payload.get("object_key", ""),
            "gsi1pk": payload["tenant_id"],
            "gsi1sk": utc_now(),
        }
        create_record(self._table, metadata)
        intake_key = payload.get("object_key") or (
            f"incoming/{payload['tenant_id']}/{execution_id}.json"
        )
        self._s3.put_object(
            Bucket=self._settings.incoming_bucket_name,
            Key=intake_key,
            Body=json.dumps(payload).encode("utf-8"),
            ContentType="application/json",
        )
        self._queue.send_message(
            QueueUrl=self._settings.inbound_queue_url,
            MessageBody=json.dumps(
                {
                    "execution_id": execution_id,
                    "payload": payload,
                    "checksum": checksum,
                }
            ),
            MessageGroupId=payload["tenant_id"],
            MessageDeduplicationId=execution_id,
        )
        metric("IntakeAccepted", 1, Tenant=payload["tenant_id"])
        return {**metadata, "object_key": intake_key}

    def process_execution(self, message: dict[str, Any]) -> dict[str, Any]:
        execution_id = message["execution_id"]
        payload = message["payload"]
        update_record(
            self._table,
            execution_id,
            status="PROCESSING",
            updated_at=utc_now(),
        )
        self._validate(payload)

        result = {
            "execution_id": execution_id,
            "normalized_status": "APPROVED",
            "tenant_id": payload["tenant_id"],
            "document_type": payload["document_type"],
            "processed_at": utc_now(),
        }
        result_key = f"results/{payload['tenant_id']}/{execution_id}.json"
        self._s3.put_object(
            Bucket=self._settings.results_bucket_name,
            Key=result_key,
            Body=json.dumps(result).encode("utf-8"),
            ContentType="application/json",
        )
        update_record(
            self._table,
            execution_id,
            status="COMPLETED",
            result_key=result_key,
            updated_at=utc_now(),
        )
        self._publish_notification(execution_id, "COMPLETED", payload["tenant_id"])
        metric("ExecutionCompleted", 1, Tenant=payload["tenant_id"])
        return result

    def fail_execution(self, execution_id: str, tenant_id: str, reason: str) -> None:
        update_record(
            self._table,
            execution_id,
            status="FAILED",
            failure_reason=reason,
            updated_at=utc_now(),
        )
        self._publish_notification(execution_id, "FAILED", tenant_id, reason)
        metric("ExecutionFailed", 1, Tenant=tenant_id)

    def get_execution(self, execution_id: str) -> dict[str, Any] | None:
        return get_record(self._table, execution_id)

    def _publish_notification(
        self,
        execution_id: str,
        status: str,
        tenant_id: str,
        reason: str | None = None,
    ) -> None:
        message = {
            "execution_id": execution_id,
            "status": status,
            "tenant_id": tenant_id,
            "reason": reason,
        }
        self._sns.publish(
            TopicArn=self._settings.notifications_topic_arn,
            Subject=f"execution-{status.lower()}",
            Message=json.dumps(message),
        )
        log("notification published", execution_id=execution_id, status=status, tenant_id=tenant_id)

    def _validate(self, payload: dict[str, Any]) -> None:
        required_fields = ["tenant_id", "source_system", "document_type", "submitted_by"]
        missing_fields = [field for field in required_fields if not payload.get(field)]
        if missing_fields:
            raise ValueError(f"Missing required fields: {', '.join(missing_fields)}")

        allowed_document_types = self._allowed_document_types()
        if payload["document_type"] not in allowed_document_types:
            raise ValueError(
                f"Unsupported document_type '{payload['document_type']}'. "
                f"Expected one of: {', '.join(sorted(allowed_document_types))}"
            )

    def _allowed_document_types(self) -> set[str]:
        response = self._ssm.get_parameter(
            Name=self._settings.allowed_document_types_parameter_name,
            WithDecryption=True,
        )
        value = response["Parameter"]["Value"]
        return {item.strip() for item in value.split(",") if item.strip()}
