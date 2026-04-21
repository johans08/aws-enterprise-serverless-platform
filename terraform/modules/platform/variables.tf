variable "project" {
  type = string
}

variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "stage", "prod"], var.environment)
    error_message = "environment must be one of dev, stage, prod."
  }
}

variable "aws_region" {
  type = string
}

variable "owner" {
  type = string
}

variable "cost_center" {
  type = string
}

variable "lambda_source_dir" {
  type = string
}

variable "enable_waf" {
  type    = bool
  default = true
}

variable "tags" {
  type    = map(string)
  default = {}
}

