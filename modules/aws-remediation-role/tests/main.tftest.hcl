# Offline: `tofu test` with a mocked AWS provider.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
  mock_resource "aws_iam_policy" {
    defaults = { arn = "arn:aws:iam::123456789012:policy/infralens/infralens-remediation-test" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/infralens/infralens-remediation-test" }
  }
}

variables {
  trusted_principal_arns = ["arn:aws:iam::123456789012:role/infralens-runner"]
}

run "defaults_allow_four_reversible_actions" {
  command = plan

  assert {
    condition     = toset(local.write_actions) == toset(["ec2:ReleaseAddress", "ec2:DeleteVolume", "ec2:StopInstances", "ec2:ModifyVolume"])
    error_message = "Default write actions changed."
  }

  assert {
    condition     = aws_iam_role.this.max_session_duration == 3600
    error_message = "Sessions must be short."
  }
}

run "actions_can_be_turned_off" {
  command = plan

  variables {
    allow_stop_instance = false
    allow_delete_volume = false
    allow_modify_volume = false
  }

  assert {
    condition     = length(local.write_actions) == 1 && local.write_actions[0] == "ec2:ReleaseAddress"
    error_message = "Only ReleaseAddress should remain."
  }
}

run "needs_a_trusted_principal" {
  command = plan

  variables {
    trusted_principal_arns = []
  }

  expect_failures = [var.trusted_principal_arns]
}

run "rejects_short_external_id" {
  command = plan

  variables {
    external_id = "short"
  }

  expect_failures = [var.external_id]
}
