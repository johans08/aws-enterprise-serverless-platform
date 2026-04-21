"""SQS processor handler."""

from __future__ import annotations

import json
from typing import Any

from common.config import load_settings
from common.observability import log
from common.service import PlatformService


def handler(event: dict[str, Any], _context: Any) -> dict[str, Any]:
    settings = load_settings()
    service = PlatformService(settings)

    for record in event["Records"]:
        message = json.loads(record["body"])
        execution_id = message["execution_id"]
        tenant_id = message["payload"]["tenant_id"]
        try:
            result = service.process_execution(message)
            log(
                "execution processed",
                execution_id=execution_id,
                tenant_id=tenant_id,
                result=result,
            )
        except ValueError as exc:
            service.fail_execution(execution_id, tenant_id, str(exc))
            log("validation failed", execution_id=execution_id, reason=str(exc))
        except Exception:
            log("unexpected processing error", execution_id=execution_id, tenant_id=tenant_id)
            raise

    return {"batchItemFailures": []}
