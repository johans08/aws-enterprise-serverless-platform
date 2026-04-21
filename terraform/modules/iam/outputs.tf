output "intake_role_arn" {
  value = aws_iam_role.intake.arn
}

output "status_role_arn" {
  value = aws_iam_role.status.arn
}

output "processor_role_arn" {
  value = aws_iam_role.processor.arn
}

