data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "intake" {
  statement {
    sid = "Logs"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["arn:aws:logs:*:*:*"]
  }

  statement {
    sid = "MetadataWrite"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
    ]
    resources = [var.metadata_table_arn]
  }

  statement {
    sid = "QueueSend"
    actions = ["sqs:SendMessage"]
    resources = [var.incoming_queue_arn]
  }

  statement {
    sid = "IncomingStorage"
    actions = ["s3:PutObject"]
    resources = ["${var.incoming_bucket_arn}/*"]
  }

  statement {
    sid = "KmsUsage"
    actions = [
      "kms:Decrypt",
      "kms:Encrypt",
      "kms:GenerateDataKey",
    ]
    resources = [var.kms_key_arn]
  }
}

data "aws_iam_policy_document" "status" {
  statement {
    sid = "Logs"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["arn:aws:logs:*:*:*"]
  }

  statement {
    sid = "MetadataRead"
    actions = ["dynamodb:GetItem"]
    resources = [var.metadata_table_arn]
  }
}

data "aws_iam_policy_document" "processor" {
  statement {
    sid = "Logs"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["arn:aws:logs:*:*:*"]
  }

  statement {
    sid = "MetadataWrite"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:UpdateItem",
    ]
    resources = [var.metadata_table_arn]
  }

  statement {
    sid = "QueueConsume"
    actions = [
      "sqs:ChangeMessageVisibility",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:ReceiveMessage",
    ]
    resources = [var.incoming_queue_arn]
  }

  statement {
    sid = "ResultStorage"
    actions = ["s3:PutObject"]
    resources = ["${var.results_bucket_arn}/*"]
  }

  statement {
    sid = "Notifications"
    actions = ["sns:Publish"]
    resources = [var.notifications_topic_arn]
  }

  statement {
    sid = "ReadOperationalConfig"
    actions = ["ssm:GetParameter"]
    resources = [var.ssm_parameter_arn]
  }

  statement {
    sid = "KmsUsage"
    actions = [
      "kms:Decrypt",
      "kms:Encrypt",
      "kms:GenerateDataKey",
    ]
    resources = [var.kms_key_arn]
  }
}

resource "aws_iam_role" "intake" {
  name               = "${var.project}-${var.environment}-intake-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-intake-role"
  })
}

resource "aws_iam_role" "status" {
  name               = "${var.project}-${var.environment}-status-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-status-role"
  })
}

resource "aws_iam_role" "processor" {
  name               = "${var.project}-${var.environment}-processor-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = merge(var.tags, {
    Name = "${var.project}-${var.environment}-processor-role"
  })
}

resource "aws_iam_role_policy" "intake" {
  name   = "${var.project}-${var.environment}-intake-policy"
  role   = aws_iam_role.intake.id
  policy = data.aws_iam_policy_document.intake.json
}

resource "aws_iam_role_policy" "status" {
  name   = "${var.project}-${var.environment}-status-policy"
  role   = aws_iam_role.status.id
  policy = data.aws_iam_policy_document.status.json
}

resource "aws_iam_role_policy" "processor" {
  name   = "${var.project}-${var.environment}-processor-policy"
  role   = aws_iam_role.processor.id
  policy = data.aws_iam_policy_document.processor.json
}
