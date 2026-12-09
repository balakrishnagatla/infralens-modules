# Runs offline: `tofu test` with a mocked AWS provider, no credentials needed.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_iam_policy" {
    defaults = {
      arn = "arn:aws:iam::123456789012:policy/infralens/infralens-readonly-test"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/infralens/infralens-readonly-test"
    }
  }
}

variables {
  trusted_principal_arns = ["arn:aws:iam::123456789012:role/infralens-runner"]
}

run "default_creates_policy_and_role" {
  command = plan

  assert {
    condition     = length(aws_iam_role.this) == 1
    error_message = "A role should be created by default."
  }

  assert {
    condition     = aws_iam_role.this[0].max_session_duration == 3600
    error_message = "Default session should be 1 hour."
  }

  assert {
    condition     = alltrue([for a in local.readonly_actions : can(regex(":(Describe|List|Get|Lookup|Filter)", a))])
    error_message = "Every allowed action must be read-only."
  }

  assert {
    condition     = contains(local.denied_actions, "secretsmanager:GetSecretValue") && contains(local.denied_actions, "s3:GetObject*")
    error_message = "Data reads must be explicitly denied."
  }
}

run "cost_driver_checks_are_covered" {
  command = plan

  assert {
    condition = alltrue([for a in [
      "ec2:DescribeVolumes", "ec2:DescribeNatGateways", "cloudwatch:GetMetricStatistics", "cloudwatch:GetMetricData", "logs:DescribeLogGroups",
      "elasticloadbalancing:DescribeLoadBalancers", "elasticloadbalancing:DescribeTargetGroups",
      "elasticloadbalancing:DescribeTargetHealth", "s3:ListAllMyBuckets", "s3:GetBucketLocation",
      "s3:GetLifecycleConfiguration", "s3:ListBucketMultipartUploads", "s3:ListMultipartUploadParts",
    ] : contains(local.readonly_actions, a)])
    error_message = "The v0.12 cost driver checks need these read actions."
  }
}

run "organization_read_is_off_by_default" {
  command = plan

  assert {
    condition     = !contains(output.allowed_actions, "organizations:ListAccounts") && !contains(output.allowed_actions, "organizations:DescribeOrganization")
    error_message = "Organizations access must be opt-in."
  }

  assert {
    condition     = var.role_name == null
    error_message = "Without role_name the role name is generated."
  }
}

run "organization_read_adds_only_list_and_describe" {
  command = plan

  variables {
    allow_organization_read = true
  }

  assert {
    condition     = contains(output.allowed_actions, "organizations:ListAccounts") && contains(output.allowed_actions, "organizations:DescribeOrganization")
    error_message = "allow_organization_read should allow ListAccounts and DescribeOrganization."
  }

  assert {
    condition     = alltrue([for a in local.organization_actions : can(regex("^organizations:(List|Describe)", a))])
    error_message = "Organizations access must stay read-only."
  }

  assert {
    condition     = length(local.organization_actions) == 2
    error_message = "Only the two discovery calls are allowed."
  }
}

run "role_name_is_used_exactly" {
  command = plan

  variables {
    role_name = "infralens-readonly"
    path      = "/"
  }

  assert {
    condition     = aws_iam_role.this[0].name == "infralens-readonly"
    error_message = "role_name should set the exact role name."
  }
}

run "rejects_bad_role_name" {
  command = plan

  variables {
    role_name = "has spaces"
  }

  expect_failures = [var.role_name]
}

run "policy_only" {
  command = plan

  variables {
    create_role            = false
    trusted_principal_arns = []
  }

  assert {
    condition     = length(aws_iam_role.this) == 0 && length(aws_iam_role_policy_attachment.readonly) == 0
    error_message = "No role should be created when create_role = false."
  }
}

run "additional_actions_are_merged_and_sorted" {
  command = plan

  variables {
    additional_actions = ["elasticloadbalancing:DescribeLoadBalancers", "ec2:DescribeVolumes"]
  }

  assert {
    condition     = contains(local.readonly_actions, "elasticloadbalancing:DescribeLoadBalancers")
    error_message = "Extra actions should be allowed."
  }

  assert {
    condition     = length(local.readonly_actions) == length(distinct(local.readonly_actions))
    error_message = "Actions should be de-duplicated."
  }
}

run "rejects_write_actions" {
  command = plan

  variables {
    additional_actions = ["ec2:TerminateInstances"]
  }

  expect_failures = [var.additional_actions]
}

run "rejects_short_external_id" {
  command = plan

  variables {
    external_id = "short"
  }

  expect_failures = [var.external_id]
}

run "role_needs_a_trusted_party" {
  command = plan

  variables {
    trusted_principal_arns = []
  }

  expect_failures = [aws_iam_role.this]
}

run "accepts_valid_external_id" {
  command = plan

  variables {
    external_id = "infralens-0123456789abcdef"
  }

  assert {
    condition     = length(aws_iam_role.this) == 1
    error_message = "A valid external ID should be accepted."
  }
}

run "exceptions_allow_own_secret_and_state" {
  command = plan

  variables {
    data_read_exceptions = [
      "arn:aws:secretsmanager:us-east-1:123456789012:secret:infralens-agent-secrets-abc123",
      "arn:aws:s3:::infralens-state-example/*",
    ]
  }

  assert {
    condition     = length(aws_iam_role.this) == 1
    error_message = "Exceptions should be accepted."
  }
}

run "rejects_wildcard_exception" {
  command = plan

  variables {
    data_read_exceptions = ["*"]
  }

  expect_failures = [var.data_read_exceptions]
}

run "inventory_is_list_only" {
  command = plan

  assert {
    condition     = alltrue([for a in local.inventory_actions : can(regex(":(List|Describe|Get)", a))])
    error_message = "Inventory actions must be list/describe/get only."
  }

  assert {
    condition     = !contains(local.inventory_actions, "lambda:ListFunctions")
    error_message = "ListFunctions exposes environment variables."
  }
}

run "inventory_can_be_turned_off" {
  command = plan

  variables {
    allow_inventory = false
  }

  assert {
    condition     = !contains(output.allowed_actions, "dynamodb:ListTables")
    error_message = "Inventory actions should be gone."
  }
}

run "cost_explorer_off_by_default" {
  command = plan

  assert {
    condition     = !contains(output.allowed_actions, "ce:GetCostAndUsage")
    error_message = "Cost Explorer must be opt-in."
  }
}

run "cost_explorer_is_read_only_when_enabled" {
  command = plan

  variables {
    allow_cost_explorer = true
  }

  assert {
    condition     = toset([for a in local.cost_explorer_actions : a]) == toset(["ce:GetCostAndUsage", "ce:GetCostAndUsageWithResources", "ce:GetDimensionValues"])
    error_message = "Only the three read-only Cost Explorer actions are allowed."
  }

  assert {
    condition     = contains(output.allowed_actions, "ce:GetCostAndUsageWithResources")
    error_message = "Cost Explorer actions should be allowed when enabled."
  }
}
