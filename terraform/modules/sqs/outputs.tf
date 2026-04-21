output "queue_arn" {
  value = aws_sqs_queue.inbound.arn
}

output "queue_url" {
  value = aws_sqs_queue.inbound.url
}

output "dlq_arn" {
  value = aws_sqs_queue.dead_letter.arn
}

output "dlq_name" {
  value = aws_sqs_queue.dead_letter.name
}

output "queue_name" {
  value = aws_sqs_queue.inbound.name
}

