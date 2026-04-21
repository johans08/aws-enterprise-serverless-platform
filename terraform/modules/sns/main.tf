resource "aws_sns_topic" "notifications" {
  name              = "${var.project}-${var.environment}-notifications"
  kms_master_key_id = var.kms_key_arn

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-notifications"
  })
}

