output "role_arn" {
  description = "ARN of the remediation role. Set it as INFRALENS_FIX_ROLE_ARN where infralens runs."
  value       = aws_iam_role.this.arn
}

output "policy_arn" {
  description = "ARN of the remediation policy."
  value       = aws_iam_policy.remediation.arn
}

output "policy_json" {
  description = "The policy document, for review."
  value       = data.aws_iam_policy_document.remediation.json
}

output "write_actions" {
  description = "The write actions this role allows."
  value       = local.write_actions
}
