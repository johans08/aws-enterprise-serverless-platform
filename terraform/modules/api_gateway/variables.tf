variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "intake_lambda_invoke_arn" {
  type = string
}

variable "status_lambda_invoke_arn" {
  type = string
}

variable "intake_lambda_function_name" {
  type = string
}

variable "status_lambda_function_name" {
  type = string
}

variable "enable_waf" {
  type    = bool
  default = true
}

variable "tags" {
  type = map(string)
}

