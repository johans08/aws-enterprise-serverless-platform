variable "function_name" {
  type = string
}

variable "description" {
  type = string
}

variable "handler" {
  type = string
}

variable "runtime" {
  type    = string
  default = "python3.11"
}

variable "timeout" {
  type    = number
  default = 30
}

variable "memory_size" {
  type    = number
  default = 256
}

variable "role_arn" {
  type = string
}

variable "source_dir" {
  type = string
}

variable "environment_variables" {
  type = map(string)
}

variable "kms_key_arn" {
  type = string
}

variable "tags" {
  type = map(string)
}

