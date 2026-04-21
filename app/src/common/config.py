"""Runtime configuration helpers."""

from __future__ import annotations

import os
from dataclasses import dataclass


@dataclass(frozen=True)
class Settings:
    metadata_table_name: str
    inbound_queue_url: str
    incoming_bucket_name: str
    results_bucket_name: str
    notifications_topic_arn: str
    allowed_document_types_parameter_name: str
    event_bus_source: str = "enterprise.serverless.platform"


def load_settings() -> Settings:
    return Settings(
        metadata_table_name=os.environ["METADATA_TABLE_NAME"],
        inbound_queue_url=os.environ["INBOUND_QUEUE_URL"],
        incoming_bucket_name=os.environ["INCOMING_BUCKET_NAME"],
        results_bucket_name=os.environ["RESULTS_BUCKET_NAME"],
        notifications_topic_arn=os.environ["NOTIFICATIONS_TOPIC_ARN"],
        allowed_document_types_parameter_name=os.environ["ALLOWED_DOCUMENT_TYPES_PARAMETER_NAME"],
    )
