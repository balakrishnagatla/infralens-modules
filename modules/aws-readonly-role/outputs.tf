output "policy_arn" {
  description = "ARN of the read-only IAM policy."
  value       = aws_iam_policy.readonly.arn
}

output "policy_json" {
  description = "The read-only policy document, for review or reuse."
  value       = data.aws_iam_policy_document.readonly.json
}

output "role_arn" {
  description = "ARN of the read-only role (null when create_role = false)."
  value       = var.create_role ? aws_iam_role.this[0].arn : null
}

output "role_name" {
  description = "Name of the read-only role (null when create_role = false)."
  value       = var.create_role ? aws_iam_role.this[0].name : null
}

output "allowed_actions" {
  description = "Every action the policy allows."
  value       = concat(local.readonly_actions, var.allow_inventory ? concat(local.inventory_actions, ["apigateway:GET"]) : [], var.allow_cost_explorer ? local.cost_explorer_actions : [], var.allow_organization_read ? local.organization_actions : [])
}
