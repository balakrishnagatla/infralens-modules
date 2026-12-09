# Deploy the infralens read-only role into member accounts of an AWS Organization, from the management account.
#
# Each member account is reached with the role AWS Organizations creates when it creates the account
# (OrganizationAccountAccessRole). The new role there trusts ONE principal: the identity infralens runs as,
# usually a role in the management or a tooling account. The role is named "infralens-readonly" with path "/",
# which is what infralens assumes by default (INFRALENS_AWS_ROLE_NAME).
#
# OpenTofu provider aliases are static, so this example lists two member accounts. For more accounts add an
# alias and a module block per account (or generate them), or run the same module from a CloudFormation
# StackSet or your account-vending pipeline.
#
# Then run infralens from the scanning principal:
#   INFRALENS_AWS_ACCOUNTS=organization INFRALENS_AWS_EXTERNAL_ID=<external_id> infralens scan
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0, < 7.0" }
  }
}

variable "scanner_principal_arn" {
  description = "IAM role or user that runs infralens (it assumes the read-only role in each account), e.g. arn:aws:iam::<management account id>:role/infralens-runner."
  type        = string
}

variable "external_id" {
  description = "External ID the scanner must pass when it assumes the role (16+ characters). Set the same value in INFRALENS_AWS_EXTERNAL_ID."
  type        = string
  sensitive   = true
}

variable "member_account_a" {
  description = "12-digit id of the first member account."
  type        = string
}

variable "member_account_b" {
  description = "12-digit id of the second member account."
  type        = string
}

variable "organization_access_role" {
  description = "Role in each member account that the management account can assume to deploy (created by AWS Organizations)."
  type        = string
  default     = "OrganizationAccountAccessRole"
}

# Management account: the identity applying this configuration.
provider "aws" {
  region = "us-east-1"
}

provider "aws" {
  alias  = "member_a"
  region = "us-east-1"

  assume_role {
    role_arn = "arn:aws:iam::${var.member_account_a}:role/${var.organization_access_role}"
  }
}

provider "aws" {
  alias  = "member_b"
  region = "us-east-1"

  assume_role {
    role_arn = "arn:aws:iam::${var.member_account_b}:role/${var.organization_access_role}"
  }
}

locals {
  role_name = "infralens-readonly"
}

module "readonly_member_a" {
  source = "../.."

  providers = { aws = aws.member_a }

  role_name              = local.role_name
  path                   = "/"
  trusted_principal_arns = [var.scanner_principal_arn]
  external_id            = var.external_id
  allow_cost_explorer    = false # Cost Explorer is read once from the management account, not per member
}

module "readonly_member_b" {
  source = "../.."

  providers = { aws = aws.member_b }

  role_name              = local.role_name
  path                   = "/"
  trusted_principal_arns = [var.scanner_principal_arn]
  external_id            = var.external_id
  allow_cost_explorer    = false
}

# Management account: the policy for the scanning principal. Attach it to that role (or reuse
# module.scanner.policy_arn below). It lets infralens list the Organization and assume the member roles.
module "scanner" {
  source = "../.."

  name                    = "infralens-org-scanner"
  create_role             = false
  allow_organization_read = true
  allow_cost_explorer     = true # one Cost Explorer fetch from here, grouped by service and account
}

data "aws_iam_policy_document" "assume_members" {
  statement {
    sid     = "AssumeInfralensReadOnlyInMembers"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    resources = [
      "arn:aws:iam::${var.member_account_a}:role/${local.role_name}",
      "arn:aws:iam::${var.member_account_b}:role/${local.role_name}",
    ]
  }
}

output "member_role_arns" {
  value = [module.readonly_member_a.role_arn, module.readonly_member_b.role_arn]
}

output "scanner_policy_arn" {
  description = "Attach to the scanning principal: organizations:List*/Describe* and Cost Explorer reads."
  value       = module.scanner.policy_arn
}

output "scanner_assume_role_policy_json" {
  description = "Attach to the scanning principal: sts:AssumeRole on the member roles only."
  value       = data.aws_iam_policy_document.assume_members.json
}
