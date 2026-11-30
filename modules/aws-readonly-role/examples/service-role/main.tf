# Role for infralens running on AWS (Lambda daily scan + App Runner MCP server),
# plus cross-account access from a central account with an external ID.
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0, < 7.0" }
  }
}

provider "aws" {
  region = "us-east-1"
}

variable "central_account_role_arn" {
  description = "Role in your central/tooling account that runs infralens."
  type        = string
}

variable "external_id" {
  type      = string
  sensitive = true
}

module "infralens_readonly" {
  source = "../.."

  name                   = "infralens-scanner"
  trusted_services       = ["lambda.amazonaws.com", "tasks.apprunner.amazonaws.com"]
  trusted_principal_arns = [var.central_account_role_arn]
  external_id            = var.external_id
  additional_actions     = ["elasticloadbalancing:DescribeLoadBalancers"]

  # The Lambda reads its own secret and state file; everything else stays denied.
  data_read_exceptions = [
    "arn:aws:secretsmanager:us-east-1:123456789012:secret:infralens-agent-secrets-*",
    "arn:aws:s3:::infralens-state-*/*",
  ]

  tags = { team = "platform" }
}

output "role_arn" {
  value = module.infralens_readonly.role_arn
}
