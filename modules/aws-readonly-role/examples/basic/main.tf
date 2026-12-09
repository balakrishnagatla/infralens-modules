# Role that a person or tool in the same account assumes to run infralens.
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0, < 7.0" }
  }
}

provider "aws" {
  region = "us-east-1"
}

data "aws_caller_identity" "current" {}

module "infralens_readonly" {
  source = "../.."

  trusted_principal_arns = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]

  # Optional: let infralens read billed costs from Cost Explorer (AWS bills ~$0.01 per API request).
  allow_cost_explorer = true
}

output "role_arn" {
  value = module.infralens_readonly.role_arn
}
