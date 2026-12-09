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
    "ec2:DescribeNatGateways",
    "elasticloadbalancing:DescribeLoadBalancers",
    "elasticloadbalancing:DescribeTargetGroups",
    "elasticloadbalancing:DescribeTargetHealth",
    "elasticloadbalancing:DescribeTags",
    "s3:ListAllMyBuckets",
    "s3:GetBucketLocation",
    "s3:GetLifecycleConfiguration",
    "s3:ListBucketMultipartUploads",
    "s3:ListMultipartUploadParts",
    "s3:GetBucketTagging",
    "rds:DescribeDBInstances",
    "cloudwatch:GetMetricStatistics",
    "cloudwatch:GetMetricData",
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

  # infralens exit report: names, counts and sizes only. Lambda is counted through account settings, never
  # ListFunctions, because function configurations include environment variables.
  inventory_actions = [
    "rds:DescribeDBClusters",
    "dynamodb:ListTables",
    "dynamodb:DescribeTable",
    "elasticache:DescribeCacheClusters",
    "lambda:GetAccountSettings",
    "sqs:ListQueues",
    "sns:ListTopics",
    "kinesis:ListStreams",
    "eks:ListClusters",
    "ecs:ListClusters",
    "states:ListStateMachines",
    "cognito-idp:ListUserPools",
    "s3:ListAllMyBuckets",
    "s3:GetBucketLocation",
  ]

  # Billed-cost reads (opt-in). Cost Explorer has no resource-level ARNs, so Resource must be "*".
  cost_explorer_actions = [
    "ce:GetCostAndUsage",
    "ce:GetCostAndUsageWithResources",
    "ce:GetDimensionValues",
  ]

  # Multi-account discovery (opt-in): account ids and names only. Organizations has no resource-level ARNs for these.
  organization_actions = [
    "organizations:ListAccounts",
    "organizations:DescribeOrganization",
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
    for_each = var.allow_inventory ? [1] : []
    content {
      sid       = "ExitReportInventory"
      effect    = "Allow"
      actions   = local.inventory_actions
      resources = ["*"]
    }
  }

  dynamic "statement" {
    for_each = var.allow_inventory ? [1] : []
    content {
      # Only the API list (apigatewayv2 GetApis); never /apikeys, whose values are secrets.
      sid       = "ExitReportApiGateway"
      effect    = "Allow"
      actions   = ["apigateway:GET"]
      resources = ["arn:aws:apigateway:*::/apis"]
    }
  }

  dynamic "statement" {
    for_each = var.allow_organization_read ? [1] : []
    content {
      sid       = "OrganizationRead"
      effect    = "Allow"
      actions   = local.organization_actions
      resources = ["*"]
    }
  }

  dynamic "statement" {
    for_each = var.allow_cost_explorer ? [1] : []
    content {
      sid       = "CostExplorerRead"
      effect    = "Allow"
      actions   = local.cost_explorer_actions
      resources = ["*"]
    }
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
        # nonsensitive: older OpenTofu rejects a sensitive value in for_each; only "is it set" is revealed
        for_each = nonsensitive(var.external_id != "") ? [1] : []
        content {
          test     = "StringEquals"
          variable = "sts:ExternalId"
          values   = [var.external_id]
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

  name                 = var.role_name
  name_prefix          = var.role_name == null ? "${var.name}-" : null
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
