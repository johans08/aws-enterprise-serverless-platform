"""Structured logging and metrics helpers."""

from __future__ import annotations

import json
import logging
from datetime import UTC, datetime
from typing import Any

LOGGER = logging.getLogger()
LOGGER.setLevel(logging.INFO)


def log(message: str, **context: Any) -> None:
    payload = {"message": message, **context}
    LOGGER.info(json.dumps(payload, default=str))


def metric(name: str, value: int, unit: str = "Count", **dimensions: str) -> None:
    payload = {
        "_aws": {
            "Timestamp": int(datetime.now(UTC).timestamp() * 1000),
            "CloudWatchMetrics": [
                {
                    "Namespace": "EnterpriseServerlessPlatform",
                    "Dimensions": [list(dimensions.keys())],
                    "Metrics": [{"Name": name, "Unit": unit}],
                }
            ],
        },
        name: value,
        **dimensions,
    }
    LOGGER.info(json.dumps(payload))
