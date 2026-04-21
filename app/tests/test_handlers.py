from __future__ import annotations

import json
import os
from typing import Any

from handlers import intake, processor, status


class FakeTable:
    def __init__(self) -> None:
        self.items: dict[tuple[str, str], dict[str, Any]] = {}

    def put_item(self, Item: dict[str, Any], ConditionExpression: str) -> None:
        key = (Item["pk"], Item["sk"])
        if key in self.items:
            raise RuntimeError("ConditionalCheckFailedException")
        self.items[key] = Item

    def get_item(self, Key: dict[str, Any]) -> dict[str, Any]:
        item = self.items.get((Key["pk"], Key["sk"]))
        return {"Item": item} if item else {}

    def update_item(
        self,
        Key: dict[str, Any],
        UpdateExpression: str,
        ExpressionAttributeNames: dict[str, str],
        ExpressionAttributeValues: dict[str, Any],
    ) -> None:
        item = self.items[(Key["pk"], Key["sk"])]
        for name_key, field in ExpressionAttributeNames.items():
            value_key = name_key.replace("#k", ":v")
            item[field] = ExpressionAttributeValues[value_key]


class FakeDynamoResource:
    def __init__(self, table: FakeTable) -> None:
        self._table = table

    def Table(self, _name: str) -> FakeTable:
        return self._table


class FakeSqsClient:
    def __init__(self) -> None:
        self.messages: list[dict[str, Any]] = []

    def send_message(self, **kwargs: Any) -> None:
        self.messages.append(kwargs)


class FakeS3Client:
    def __init__(self) -> None:
        self.objects: list[dict[str, Any]] = []

    def put_object(self, **kwargs: Any) -> None:
        self.objects.append(kwargs)


class FakeSnsClient:
    def __init__(self) -> None:
        self.notifications: list[dict[str, Any]] = []

    def publish(self, **kwargs: Any) -> None:
        self.notifications.append(kwargs)


class FakeSsmClient:
    def get_parameter(self, Name: str, WithDecryption: bool) -> dict[str, Any]:
        return {
            "Parameter": {
                "Name": Name,
                "Type": "SecureString" if WithDecryption else "String",
                "Value": "invoice,purchase-order,customer-event",
            }
        }


def _set_env() -> None:
    os.environ["METADATA_TABLE_NAME"] = "metadata"
    os.environ["INBOUND_QUEUE_URL"] = "https://queue.example.com"
    os.environ["INCOMING_BUCKET_NAME"] = "incoming-bucket"
    os.environ["RESULTS_BUCKET_NAME"] = "results-bucket"
    os.environ["NOTIFICATIONS_TOPIC_ARN"] = "arn:aws:sns:us-east-1:111111111111:topic"
    os.environ["ALLOWED_DOCUMENT_TYPES_PARAMETER_NAME"] = "/platform/dev/allowed-document-types"


def _patch_boto(
    monkeypatch: Any,
) -> tuple[FakeTable, FakeSqsClient, FakeS3Client, FakeSnsClient]:
    table = FakeTable()
    sqs = FakeSqsClient()
    s3 = FakeS3Client()
    sns = FakeSnsClient()
    ssm = FakeSsmClient()

    def fake_resource(service_name: str) -> Any:
        if service_name == "dynamodb":
            return FakeDynamoResource(table)
        raise AssertionError(service_name)

    def fake_client(service_name: str) -> Any:
        if service_name == "sqs":
            return sqs
        if service_name == "s3":
            return s3
        if service_name == "sns":
            return sns
        if service_name == "ssm":
            return ssm
        raise AssertionError(service_name)

    monkeypatch.setattr("boto3.resource", fake_resource)
    monkeypatch.setattr("boto3.client", fake_client)
    return table, sqs, s3, sns


def test_happy_path(monkeypatch: Any) -> None:
    _set_env()
    table, sqs, s3, sns = _patch_boto(monkeypatch)

    intake_response = intake.handler(
        {
            "body": json.dumps(
                {
                    "idempotency_key": "exec-001",
                    "tenant_id": "tenant-a",
                    "source_system": "erp",
                    "document_type": "invoice",
                    "submitted_by": "finance@app.example",
                    "object_key": "incoming/invoice-001.pdf",
                }
            )
        },
        None,
    )

    assert intake_response["statusCode"] == 202
    assert len(sqs.messages) == 1
    assert s3.objects[0]["Bucket"] == "incoming-bucket"

    processor.handler({"Records": [{"body": sqs.messages[0]["MessageBody"]}]}, None)

    status_response = status.handler({"pathParameters": {"execution_id": "exec-001"}}, None)
    body = json.loads(status_response["body"])
    assert body["status"] == "COMPLETED"
    assert s3.objects[1]["Key"] == "results/tenant-a/exec-001.json"
    assert sns.notifications[-1]["Subject"] == "execution-completed"
    assert table.items[("exec-001", "METADATA")]["status"] == "COMPLETED"


def test_validation_error_path(monkeypatch: Any) -> None:
    _set_env()
    table, sqs, _s3, sns = _patch_boto(monkeypatch)

    intake.handler(
        {
            "body": json.dumps(
                {
                    "idempotency_key": "exec-002",
                    "tenant_id": "tenant-b",
                    "source_system": "crm",
                    "document_type": "unsupported-type",
                    "submitted_by": "ops@app.example",
                }
            )
        },
        None,
    )

    processor.handler({"Records": [{"body": sqs.messages[0]["MessageBody"]}]}, None)

    record = table.items[("exec-002", "METADATA")]
    assert record["status"] == "FAILED"
    assert "Unsupported document_type" in record["failure_reason"]
    assert sns.notifications[-1]["Subject"] == "execution-failed"
