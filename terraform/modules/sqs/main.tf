resource "aws_sqs_queue" "dead_letter" {
  name                        = "${var.project}-${var.environment}-ingest-dlq.fifo"
  fifo_queue                  = true
  content_based_deduplication = false
  kms_master_key_id           = var.kms_key_arn
  message_retention_seconds   = 1209600

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-ingest-dlq"
  })
}

resource "aws_sqs_queue" "inbound" {
  name                        = "${var.project}-${var.environment}-ingest.fifo"
  fifo_queue                  = true
  content_based_deduplication = false
  kms_master_key_id           = var.kms_key_arn
  visibility_timeout_seconds  = 180
  message_retention_seconds   = 345600

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dead_letter.arn
    maxReceiveCount     = 3
  })

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-ingest"
  })
}

