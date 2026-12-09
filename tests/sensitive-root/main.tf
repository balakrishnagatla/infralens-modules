# Plans both modules from a root that passes external_id as a sensitive variable, the way
# the infralens quickstart does. CI runs it on the oldest supported OpenTofu and the latest.
# No AWS credentials are needed: the provider skips every API call during plan.
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0, < 7.0" }
  }
}

variable "external_id" {
  type      = string
  sensitive = true
  default   = "0123456789abcdef0123"
}

provider "aws" {
  region                      = "us-east-2"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

module "readonly" {
  source                 = "../../modules/aws-readonly-role"
  role_name              = "infralens-readonly"
  path                   = "/"
  trusted_principal_arns = ["arn:aws:iam::123456789012:root"]
  external_id            = var.external_id
}

module "remediation" {
  source                 = "../../modules/aws-remediation-role"
  trusted_principal_arns = ["arn:aws:iam::123456789012:root"]
  external_id            = var.external_id
}
