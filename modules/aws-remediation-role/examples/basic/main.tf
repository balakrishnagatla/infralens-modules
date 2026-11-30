terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0, < 7.0" }
  }
}

provider "aws" {
  region = "us-east-1"
}

variable "infralens_runner_arn" {
  description = "The role or user that runs the infralens MCP server or CLI."
  type        = string
}

variable "external_id" {
  type      = string
  sensitive = true
}

module "infralens_remediation" {
  source = "../.."

  trusted_principal_arns = [var.infralens_runner_arn]
  external_id            = var.external_id
  allow_stop_instance    = false # start with IPs and volumes only
  regions                = ["us-east-1"]
}

output "role_arn" {
  value = module.infralens_remediation.role_arn
}
