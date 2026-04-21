output "incoming_bucket_name" {
  value = aws_s3_bucket.incoming.bucket
}

output "incoming_bucket_arn" {
  value = aws_s3_bucket.incoming.arn
}

output "results_bucket_name" {
  value = aws_s3_bucket.results.bucket
}

output "results_bucket_arn" {
  value = aws_s3_bucket.results.arn
}

