locals {
  tags = merge(var.tags, {
    Project     = var.project
    Environment = var.environment
    Owner       = var.owner
    CostCenter  = var.cost_center
    ManagedBy   = "Terraform"
  })
}

module "kms" {
  source = "../kms"

  project     = var.project
  environment = var.environment
  tags        = local.tags
}

module "storage" {
  source = "../s3"

  project     = var.project
  environment = var.environment
  kms_key_arn = module.kms.key_arn
  tags        = local.tags
}

module "metadata" {
  source = "../dynamodb"

  project     = var.project
  environment = var.environment
  kms_key_arn = module.kms.key_arn
  tags        = local.tags
}

module "queue" {
  source = "../sqs"

  project     = var.project
  environment = var.environment
  kms_key_arn = module.kms.key_arn
  tags        = local.tags
}

module "notifications" {
  source = "../sns"

  project     = var.project
  environment = var.environment
  kms_key_arn = module.kms.key_arn
  tags        = local.tags
}

module "iam" {
  source = "../iam"

  project                 = var.project
  environment             = var.environment
  metadata_table_arn      = module.metadata.table_arn
  incoming_queue_arn      = module.queue.queue_arn
  incoming_bucket_arn     = module.storage.incoming_bucket_arn
  results_bucket_arn      = module.storage.results_bucket_arn
  notifications_topic_arn = module.notifications.topic_arn
  ssm_parameter_arn       = aws_ssm_parameter.allowed_document_types.arn
  kms_key_arn             = module.kms.key_arn
  tags                    = local.tags
}

resource "aws_ssm_parameter" "allowed_document_types" {
  name   = "/${var.project}/${var.environment}/allowed-document-types"
  type   = "SecureString"
  value  = "invoice,purchase-order,customer-event"
  key_id = module.kms.key_arn

  tags = local.tags
}

locals {
  lambda_env = {
    METADATA_TABLE_NAME     = module.metadata.table_name
    INBOUND_QUEUE_URL       = module.queue.queue_url
    INCOMING_BUCKET_NAME    = module.storage.incoming_bucket_name
    RESULTS_BUCKET_NAME     = module.storage.results_bucket_name
    NOTIFICATIONS_TOPIC_ARN = module.notifications.topic_arn
    ALLOWED_DOCUMENT_TYPES_PARAMETER_NAME = aws_ssm_parameter.allowed_document_types.name
  }
}

module "intake_lambda" {
  source = "../lambda"

  function_name         = "${var.project}-${var.environment}-intake"
  description           = "Receives requests, persists metadata and enqueues work"
  handler               = "handlers.intake.handler"
  role_arn              = module.iam.intake_role_arn
  source_dir            = var.lambda_source_dir
  environment_variables = local.lambda_env
  kms_key_arn           = module.kms.key_arn
  tags                  = local.tags
}

module "status_lambda" {
  source = "../lambda"

  function_name         = "${var.project}-${var.environment}-status"
  description           = "Returns execution metadata for operators and clients"
  handler               = "handlers.status.handler"
  role_arn              = module.iam.status_role_arn
  source_dir            = var.lambda_source_dir
  environment_variables = local.lambda_env
  kms_key_arn           = module.kms.key_arn
  tags                  = local.tags
}

module "processor_lambda" {
  source = "../lambda"

  function_name         = "${var.project}-${var.environment}-processor"
  description           = "Processes queued workloads and publishes outcomes"
  handler               = "handlers.processor.handler"
  role_arn              = module.iam.processor_role_arn
  source_dir            = var.lambda_source_dir
  environment_variables = local.lambda_env
  timeout               = 60
  memory_size           = 512
  kms_key_arn           = module.kms.key_arn
  tags                  = local.tags
}

resource "aws_lambda_event_source_mapping" "processor" {
  event_source_arn        = module.queue.queue_arn
  function_name           = module.processor_lambda.function_name
  batch_size              = 10
  maximum_batching_window_in_seconds = 5
  function_response_types = ["ReportBatchItemFailures"]
}

module "api" {
  source = "../api_gateway"

  project                      = var.project
  environment                  = var.environment
  intake_lambda_invoke_arn     = module.intake_lambda.invoke_arn
  status_lambda_invoke_arn     = module.status_lambda.invoke_arn
  intake_lambda_function_name  = module.intake_lambda.function_name
  status_lambda_function_name  = module.status_lambda.function_name
  enable_waf                   = var.enable_waf
  tags                         = local.tags
}

module "monitoring" {
  source = "../monitoring"

  project               = var.project
  environment           = var.environment
  processor_lambda_name = module.processor_lambda.function_name
  queue_name            = module.queue.queue_name
  dlq_name              = module.queue.dlq_name
  alarm_topic_arn       = module.notifications.topic_arn
  tags                  = local.tags
}
