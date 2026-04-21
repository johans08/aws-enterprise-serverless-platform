variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "metadata_table_arn" {
  type = string
}

variable "incoming_queue_arn" {
  type = string
}

variable "incoming_bucket_arn" {
  type = string
}

variable "results_bucket_arn" {
  type = string
}

variable "notifications_topic_arn" {
  type = string
}

variable "ssm_parameter_arn" {
  type = string
}

variable "kms_key_arn" {
  type = string
}

variable "tags" {
  type = map(string)
}
