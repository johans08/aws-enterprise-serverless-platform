output "api_endpoint" {
  value = module.api.api_endpoint
}

output "incoming_bucket_name" {
  value = module.storage.incoming_bucket_name
}

output "results_bucket_name" {
  value = module.storage.results_bucket_name
}

output "metadata_table_name" {
  value = module.metadata.table_name
}

output "notifications_topic_arn" {
  value = module.notifications.topic_arn
}

output "dashboard_name" {
  value = module.monitoring.dashboard_name
}

