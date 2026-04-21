resource "aws_cloudwatch_metric_alarm" "processor_errors" {
  alarm_name          = "${var.project}-${var.environment}-processor-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Processor Lambda reported one or more errors"
  alarm_actions       = [var.alarm_topic_arn]

  dimensions = {
    FunctionName = var.processor_lambda_name
  }

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "queue_age" {
  alarm_name          = "${var.project}-${var.environment}-queue-age"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateAgeOfOldestMessage"
  namespace           = "AWS/SQS"
  period              = 300
  statistic           = "Maximum"
  threshold           = 300
  alarm_description   = "Messages are not being processed within five minutes"
  alarm_actions       = [var.alarm_topic_arn]

  dimensions = {
    QueueName = var.queue_name
  }

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "dlq_messages" {
  alarm_name          = "${var.project}-${var.environment}-dlq-messages"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 300
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Messages reached the DLQ and need operator action"
  alarm_actions       = [var.alarm_topic_arn]

  dimensions = {
    QueueName = var.dlq_name
  }

  tags = var.tags
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = "${var.project}-${var.environment}-ops"
  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/Lambda", "Errors", "FunctionName", var.processor_lambda_name],
            [".", "Invocations", ".", var.processor_lambda_name]
          ]
          period = 300
          stat   = "Sum"
          title  = "Processor Lambda health"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          metrics = [
            ["AWS/SQS", "ApproximateAgeOfOldestMessage", "QueueName", var.queue_name],
            [".", "ApproximateNumberOfMessagesVisible", ".", var.queue_name]
          ]
          period = 300
          stat   = "Maximum"
          title  = "Queue pressure"
        }
      }
    ]
  })
}

