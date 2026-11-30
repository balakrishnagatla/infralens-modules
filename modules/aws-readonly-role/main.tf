# Least-privilege, read-only IAM access for infralens (cost savings + reliability insights).
# Every allowed action is a describe/list/get/lookup call. Reading secret values, object
# contents and decrypting data is explicitly denied, even if another policy allows it.

locals {
  tags = merge({ app = "infralens", managed-by = "opentofu", module = "aws-readonly-role" }, var.tags)

  readonly_actions = sort(distinct(concat([
    "ec2:DescribeVolumes",
    "ec2:DescribeAddresses",
    "ec2:DescribeSnapshots",
    "ec2:DescribeInstances",
    "rds:DescribeDBInstances",
    "cloudwatch:GetMetricStatistics",
    "cloudwatch:DescribeAlarms",
    "cloudwatch:ListTagsForResource",
    "logs:DescribeLogGroups",
    "logs:FilterLogEvents",
    "cloudtrail:LookupEvents",
    "sts:GetCallerIdentity",
  ], var.additional_actions)))

  # Data-plane reads that a "read-only" role must never be able to do.
  denied_actions = [
    "s3:GetObject*",
    "secretsmanager:GetSecretValue",
    "ssm:GetParameter*",
    "kms:Decrypt",
    "dynamodb:GetItem",
    "dynamodb:BatchGetItem",
    "dynamodb:Query",
    "dynamodb:Scan",
    "rds-data:ExecuteStatement",
    "lambda:InvokeFunction",
  ]

  principal_arns_trust = length(var.trusted_principal_arns) == 0 ? [] : [{
    principals = var.trusted_principal_arns
  }]
  services_trust = length(var.trusted_services) == 0 ? [] : [{
    services = var.trusted_services
  }]
}

data "aws_iam_policy_document" "readonly" {
  statement {
    sid       = "InfralensReadOnly"
    effect    = "Allow"
    actions   = local.readonly_actions
    resources = ["*"]
  }

  dynamic "statement" {
    for_each = var.deny_data_reads ? [1] : []
    content {
      sid           = "DenyDataReads"
      effect        = "Deny"
      actions       = local.denied_actions
      resources     = length(var.data_read_exceptions) == 0 ? ["*"] : null
      not_resources = length(var.data_read_exceptions) == 0 ? null : var.data_read_exceptions
    }
  }
}

resource "aws_iam_policy" "readonly" {
  name_prefix = "${var.name}-"
  path        = var.path
  description = "infralens: read-only access for cost savings and reliability insights"
  policy      = data.aws_iam_policy_document.readonly.json
  tags        = local.tags
}

data "aws_iam_policy_document" "trust" {
  count = var.create_role ? 1 : 0

  dynamic "statement" {
    for_each = local.principal_arns_trust
    content {
      sid     = "TrustedPrincipals"
      effect  = "Allow"
      actions = ["sts:AssumeRole"]
      principals {
        type        = "AWS"
        identifiers = statement.value.principals
      }
      dynamic "condition" {
        for_each = var.external_id == "" ? [] : [var.external_id]
        content {
          test     = "StringEquals"
          variable = "sts:ExternalId"
          values   = [condition.value]
        }
      }
    }
  }

  dynamic "statement" {
    for_each = local.services_trust
    content {
      sid     = "TrustedServices"
      effect  = "Allow"
      actions = ["sts:AssumeRole"]
      principals {
        type        = "Service"
        identifiers = statement.value.services
      }
    }
  }
}

resource "aws_iam_role" "this" {
  count = var.create_role ? 1 : 0

  name_prefix          = "${var.name}-"
  path                 = var.path
  description          = "infralens: read-only role for cost savings and reliability insights"
  assume_role_policy   = data.aws_iam_policy_document.trust[0].json
  max_session_duration = var.max_session_duration
  permissions_boundary = var.permissions_boundary_arn
  tags                 = local.tags

  lifecycle {
    precondition {
      condition     = length(var.trusted_principal_arns) + length(var.trusted_services) > 0
      error_message = "Set trusted_principal_arns and/or trusted_services when create_role = true."
    }
  }
}

resource "aws_iam_role_policy_attachment" "readonly" {
  count = var.create_role ? 1 : 0

  role       = aws_iam_role.this[0].name
  policy_arn = aws_iam_policy.readonly.arn
}
