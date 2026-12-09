# aws-readonly-role

Least-privilege, **read-only** IAM policy and role for [infralens](https://github.com/balakrishnagatla/infralens):
everything it needs to find cost savings and reliability issues, and nothing more.

- Allows only describe / list / get / lookup calls (EC2 volumes, IPs, snapshots, instances; RDS; CloudWatch;
  CloudWatch Logs; CloudTrail).
- With `allow_inventory` (default on), the list-only calls the cloud exit report needs: resource names, counts and
  sizes across RDS, DynamoDB, ElastiCache, SQS, SNS, Kinesis, EKS, ECS, Step Functions, API Gateway, Cognito and
  S3. Lambda is counted through account settings, never `ListFunctions`, because that returns environment
  variables.
- With `allow_cost_explorer` (default off), read-only Cost Explorer access (`ce:GetCostAndUsage`,
  `ce:GetCostAndUsageWithResources`, `ce:GetDimensionValues`, resource `*` because Cost Explorer has no resource
  ARNs) so infralens can show billed costs. AWS charges about $0.01 per Cost Explorer API request.
- **Explicitly denies data reads** (S3 objects, Secrets Manager values, SSM parameters, KMS decrypt, DynamoDB items,
  Lambda invoke), so even a mistaken extra policy can't expose your data. If the role runs infralens itself (Lambda),
  exempt only its own secret and state bucket with `data_read_exceptions`.
- With `allow_organization_read` (default off), `organizations:ListAccounts` and `organizations:DescribeOrganization`
  so infralens can discover member accounts for a multi-account scan. Set it on the scanning identity in the
  management (or delegated-administrator) account only.
- Trust people/tools (`trusted_principal_arns`, optional external ID) and/or AWS services (`trusted_services`).
- `additional_actions` only accepts read-only action names; anything else fails validation.

## Usage

```hcl
module "infralens_readonly" {
  source = "git::https://github.com/balakrishnagatla/infralens-modules.git//modules/aws-readonly-role?ref=aws-readonly-role/v0.1.0"

  trusted_principal_arns = ["arn:aws:iam::123456789012:role/infralens-runner"]
}
```

Then run infralens with `AWS_ROLE_ARN` / an AWS profile that assumes `module.infralens_readonly.role_arn`.

Policy only (attach it to your own role):

```hcl
module "infralens_policy" {
  source      = "git::https://github.com/balakrishnagatla/infralens-modules.git//modules/aws-readonly-role?ref=aws-readonly-role/v0.1.0"
  create_role = false
}
```

More in [`examples/`](examples): `basic` (same account), `service-role` (Lambda/App Runner + cross-account with
external ID) and `organization` (the role in every member account of an AWS Organization, for infralens
multi-account scans).

## Multiple accounts (AWS Organizations)

infralens scans many accounts by assuming one read-only role per account (`INFRALENS_AWS_ACCOUNTS=organization`).
Deploy this module into each member account with `role_name = "infralens-readonly"` (what infralens assumes by
default; set `INFRALENS_AWS_ROLE_NAME` if you use another name or a path), `path = "/"`, `trusted_principal_arns`
set to the identity infralens runs as and an `external_id`. In the management account, use
`allow_organization_read = true` for that identity, plus permission to `sts:AssumeRole` on the member roles.
The [`organization` example](examples/organization) does all of this with OpenTofu provider aliases that assume
`OrganizationAccountAccessRole` in each member account.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.6 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 5.0, < 7.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 5.0, < 7.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_iam_policy.readonly](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.readonly](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_policy_document.readonly](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.trust](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_additional_actions"></a> [additional\_actions](#input\_additional\_actions) | Extra read-only actions to allow, e.g. ["elasticloadbalancing:DescribeLoadBalancers"]. Only Describe*/List*/Get*/Lookup* style actions are accepted. | `list(string)` | `[]` | no |
| <a name="input_allow_cost_explorer"></a> [allow\_cost\_explorer](#input\_allow\_cost\_explorer) | Allow read-only AWS Cost Explorer calls (ce:GetCostAndUsage, ce:GetCostAndUsageWithResources, ce:GetDimensionValues) so infralens can show billed costs. Off by default. Each Cost Explorer API request is billed by AWS (about $0.01). | `bool` | `false` | no |
| <a name="input_allow_inventory"></a> [allow\_inventory](#input\_allow\_inventory) | Allow the list-only calls the cloud exit report uses (resource names, counts and sizes; never data). | `bool` | `true` | no |
| <a name="input_allow_organization_read"></a> [allow\_organization\_read](#input\_allow\_organization\_read) | Allow read-only AWS Organizations calls (organizations:ListAccounts, organizations:DescribeOrganization) so infralens can discover member accounts for multi-account scans. Set it only on the identity infralens runs as in the management (or delegated-administrator) account. Off by default. | `bool` | `false` | no |
| <a name="input_create_role"></a> [create\_role](#input\_create\_role) | Create an IAM role with the policy attached. Set false to create only the policy and attach it yourself. | `bool` | `true` | no |
| <a name="input_data_read_exceptions"></a> [data\_read\_exceptions](#input\_data\_read\_exceptions) | Resource ARNs excluded from the data-read Deny, e.g. infralens's own state bucket objects and its own secret when the role runs infralens itself. | `list(string)` | `[]` | no |
| <a name="input_deny_data_reads"></a> [deny\_data\_reads](#input\_deny\_data\_reads) | Add an explicit Deny for data reads (S3 objects, secret values, SSM parameters, KMS decrypt, DynamoDB items, Lambda invoke). | `bool` | `true` | no |
| <a name="input_external_id"></a> [external\_id](#input\_external\_id) | External ID that principals in trusted\_principal\_arns must pass when assuming the role (recommended for cross-account access). Empty = not required. | `string` | `""` | no |
| <a name="input_max_session_duration"></a> [max\_session\_duration](#input\_max\_session\_duration) | Maximum session length in seconds (3600-43200). | `number` | `3600` | no |
| <a name="input_name"></a> [name](#input\_name) | Name prefix for the IAM policy and role. | `string` | `"infralens-readonly"` | no |
| <a name="input_path"></a> [path](#input\_path) | IAM path for the policy and role. | `string` | `"/infralens/"` | no |
| <a name="input_permissions_boundary_arn"></a> [permissions\_boundary\_arn](#input\_permissions\_boundary\_arn) | Optional permissions boundary policy ARN for the role. | `string` | `null` | no |
| <a name="input_role_name"></a> [role\_name](#input\_role\_name) | Exact name for the role. Default null = a generated name starting with name. Multi-account scans assume the same role name in every account (infralens default: infralens-readonly), so set it there, together with path = "/". | `string` | `null` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to add to every resource. | `map(string)` | `{}` | no |
| <a name="input_trusted_principal_arns"></a> [trusted\_principal\_arns](#input\_trusted\_principal\_arns) | IAM principal ARNs (users, roles or account roots) allowed to assume the role, e.g. the identity infralens runs as. | `list(string)` | `[]` | no |
| <a name="input_trusted_services"></a> [trusted\_services](#input\_trusted\_services) | AWS service principals allowed to assume the role, e.g. ["lambda.amazonaws.com", "tasks.apprunner.amazonaws.com"]. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_allowed_actions"></a> [allowed\_actions](#output\_allowed\_actions) | Every action the policy allows. |
| <a name="output_policy_arn"></a> [policy\_arn](#output\_policy\_arn) | ARN of the read-only IAM policy. |
| <a name="output_policy_json"></a> [policy\_json](#output\_policy\_json) | The read-only policy document, for review or reuse. |
| <a name="output_role_arn"></a> [role\_arn](#output\_role\_arn) | ARN of the read-only role (null when create\_role = false). |
| <a name="output_role_name"></a> [role\_name](#output\_role\_name) | Name of the read-only role (null when create\_role = false). |
<!-- END_TF_DOCS -->

## Testing

```bash
tofu init -backend=false && tofu test   # offline, mocked AWS provider
```
