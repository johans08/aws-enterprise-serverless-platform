variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "processor_lambda_name" {
  type = string
}

variable "queue_name" {
  type = string
}

variable "dlq_name" {
  type = string
}

variable "alarm_topic_arn" {
  type = string
}

variable "tags" {
  type = map(string)
}

