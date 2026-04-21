"""Persistence helpers for metadata records."""

from __future__ import annotations

from datetime import UTC, datetime
from typing import Any

from boto3.dynamodb.conditions import Key


def utc_now() -> str:
    return datetime.now(UTC).isoformat()


def create_record(table: Any, item: dict[str, Any]) -> None:
    table.put_item(Item=item, ConditionExpression="attribute_not_exists(pk)")


def update_record(table: Any, execution_id: str, **attributes: Any) -> None:
    expressions: list[str] = []
    values: dict[str, Any] = {}
    names: dict[str, str] = {}

    for index, (key, value) in enumerate(attributes.items()):
        name_key = f"#k{index}"
        value_key = f":v{index}"
        names[name_key] = key
        values[value_key] = value
        expressions.append(f"{name_key} = {value_key}")

    table.update_item(
        Key={"pk": execution_id, "sk": "METADATA"},
        UpdateExpression="SET " + ", ".join(expressions),
        ExpressionAttributeNames=names,
        ExpressionAttributeValues=values,
    )


def get_record(table: Any, execution_id: str) -> dict[str, Any] | None:
    response = table.get_item(Key={"pk": execution_id, "sk": "METADATA"})
    return response.get("Item")


def query_by_tenant(table: Any, tenant_id: str) -> list[dict[str, Any]]:
    response = table.query(
        IndexName="gsi1",
        KeyConditionExpression=Key("gsi1pk").eq(tenant_id),
        ScanIndexForward=False,
    )
    return response.get("Items", [])

