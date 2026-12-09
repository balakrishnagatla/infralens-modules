# The only write access infralens ever gets: a handful of reversible or snapshot-protected EC2 actions,
# used by "approved fixes" after a person approves each one. Resources tagged infralens-protect=true are
# off limits even if a fix is approved. Sessions last one hour at most.

locals {
  tags = merge({ app = "infralens", managed-by = "opentofu", module = "aws-remediation-role" }, var.tags)

  write_actions = concat(
    var.allow_release_ip ? ["ec2:ReleaseAddress"] : [],
    var.allow_delete_volume ? ["ec2:DeleteVolume"] : [],
    var.allow_stop_instance ? ["ec2:StopInstances"] : [],
    var.allow_modify_volume ? ["ec2:ModifyVolume"] : [],
  )

  region_condition = length(var.regions) == 0 ? [] : [{ values = var.regions }]
}

data "aws_iam_policy_document" "remediation" {
  statement {
    sid       = "ReCheckBeforeActing"
    effect    = "Allow"
    actions   = ["ec2:DescribeAddresses", "ec2:DescribeVolumes", "ec2:DescribeInstances", "ec2:DescribeSnapshots"]
    resources = ["*"]
  }

  dynamic "statement" {
    for_each = length(local.write_actions) > 0 ? [1] : []
    content {
      sid       = "ApprovedFixes"
      effect    = "Allow"
      actions   = local.write_actions
      resources = ["*"]

      dynamic "condition" {
        for_each = local.region_condition
        content {
          test     = "StringEquals"
          variable = "aws:RequestedRegion"
          values   = condition.value.values
        }
      }
    }
  }

  dynamic "statement" {
    for_each = var.allow_delete_volume ? [1] : []
    content {
      sid       = "SnapshotBeforeDelete"
      effect    = "Allow"
      actions   = ["ec2:CreateSnapshot"]
      resources = ["arn:aws:ec2:*::snapshot/*", "arn:aws:ec2:*:*:volume/*"]
    }
  }

  dynamic "statement" {
    for_each = var.allow_delete_volume ? [1] : []
    content {
      sid       = "TagOnlyNewSnapshots"
      effect    = "Allow"
      actions   = ["ec2:CreateTags"]
      resources = ["arn:aws:ec2:*::snapshot/*"]

      condition {
        test     = "StringEquals"
        variable = "ec2:CreateAction"
        values   = ["CreateSnapshot"]
      }
    }
  }

  statement {
    sid       = "NeverTouchProtected"
    effect    = "Deny"
    actions   = ["ec2:ReleaseAddress", "ec2:DeleteVolume", "ec2:StopInstances", "ec2:ModifyVolume"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/infralens-protect"
      values   = ["true"]
    }
  }
}

resource "aws_iam_policy" "remediation" {
  name_prefix = "${var.name}-"
  path        = var.path
  description = "infralens: the few write actions that approved fixes may run"
  policy      = data.aws_iam_policy_document.remediation.json
  tags        = local.tags
}

data "aws_iam_policy_document" "trust" {
  statement {
    sid     = "InfralensFixRunner"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = var.trusted_principal_arns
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

resource "aws_iam_role" "this" {
  name_prefix          = "${var.name}-"
  path                 = var.path
  description          = "infralens: runs fixes a person approved"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
  permissions_boundary = var.permissions_boundary_arn
  tags                 = local.tags
}

resource "aws_iam_role_policy_attachment" "remediation" {
  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.remediation.arn
}
