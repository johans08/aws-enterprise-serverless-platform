module "platform" {
  source = "../../modules/platform"

  project           = "aws-enterprise-serverless-platform"
  environment       = "stage"
  aws_region        = var.aws_region
  owner             = var.owner
  cost_center       = var.cost_center
  lambda_source_dir = "${path.root}/../../../app/src"
  enable_waf        = true
}

