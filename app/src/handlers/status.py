"""Query status handler."""

from __future__ import annotations

import json
from typing import Any

from common.config import load_settings
from common.service import PlatformService


def handler(event: dict[str, Any], _context: Any) -> dict[str, Any]:
    settings = load_settings()
    service = PlatformService(settings)
    execution_id = event["pathParameters"]["execution_id"]
    record = service.get_execution(execution_id)

    if not record:
        return {
            "statusCode": 404,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({"message": "Execution not found"}),
        }

    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(record, default=str),
    }

