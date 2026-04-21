"""API Gateway intake handler."""

from __future__ import annotations

import json
from typing import Any

from common.config import load_settings
from common.observability import log
from common.service import PlatformService


def handler(event: dict[str, Any], _context: Any) -> dict[str, Any]:
    settings = load_settings()
    service = PlatformService(settings)
    body = json.loads(event.get("body") or "{}")

    metadata = service.register_execution(body)
    log("execution received", execution_id=metadata["pk"], tenant_id=metadata["tenant_id"])

    return {
        "statusCode": 202,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(
            {
                "execution_id": metadata["pk"],
                "status": metadata["status"],
            }
        ),
    }

