# aws-remediation-role

The **only write access** [infralens](https://github.com/balakrishnagatla/infralens) ever gets: a role for
*approved fixes*, kept separate from the [read-only role](../aws-readonly-role).

An AI agent can only **propose** a fix. A person approves it in Slack or with `infralens fixes approve`, and only
then does infralens assume this role, re-check the resource, and act.

- Allows just four actions, each reversible or snapshot-protected: `ec2:ReleaseAddress`,
  `ec2:DeleteVolume` (after `ec2:CreateSnapshot`), `ec2:StopInstances`, and `ec2:ModifyVolume` (gp2 to gp3,
  online and non-destructive). Turn any off with `allow_*`.
- **Never touches** resources tagged `infralens-protect = true` (explicit Deny), even for an approved fix.
- Optional region limit, external ID, permissions boundary; sessions last at most one hour.

## Usage

```hcl
module "infralens_remediation" {
  source = "git::https://github.com/balakrishnagatla/infralens-modules.git//modules/aws-remediation-role?ref=aws-remediation-role/v0.1.0"

  trusted_principal_arns = ["arn:aws:iam::123456789012:role/infralens-runner"]
  external_id            = var.external_id
  regions                = ["us-east-1"]
}
```

Then, where infralens runs:

```bash
export INFRALENS_FIXES=1
export INFRALENS_FIX_ROLE_ARN=<role_arn output>
export INFRALENS_FIX_EXTERNAL_ID=<external id>
```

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
| [aws_iam_policy.remediation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.remediation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_policy_document.remediation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.trust](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_allow_delete_volume"></a> [allow\_delete\_volume](#input\_allow\_delete\_volume) | Allow snapshotting, then deleting, unattached EBS volumes. | `bool` | `true` | no |
| <a name="input_allow_modify_volume"></a> [allow\_modify\_volume](#input\_allow\_modify\_volume) | Allow changing gp2 EBS volumes to gp3 (online and non-destructive; it can be changed back). | `bool` | `true` | no |
| <a name="input_allow_release_ip"></a> [allow\_release\_ip](#input\_allow\_release\_ip) | Allow releasing unassociated Elastic IPs. | `bool` | `true` | no |
| <a name="input_allow_stop_instance"></a> [allow\_stop\_instance](#input\_allow\_stop\_instance) | Allow stopping idle EC2 instances (they can be started again). | `bool` | `true` | no |
| <a name="input_external_id"></a> [external\_id](#input\_external\_id) | External ID required to assume the role (recommended). Empty = not required. | `string` | `""` | no |
| <a name="input_name"></a> [name](#input\_name) | Name prefix for the IAM policy and role. | `string` | `"infralens-remediation"` | no |
| <a name="input_path"></a> [path](#input\_path) | IAM path for the policy and role. | `string` | `"/infralens/"` | no |
| <a name="input_permissions_boundary_arn"></a> [permissions\_boundary\_arn](#input\_permissions\_boundary\_arn) | Optional permissions boundary policy ARN for the role. | `string` | `null` | no |
| <a name="input_regions"></a> [regions](#input\_regions) | Regions the role may act in. Empty = any region. | `list(string)` | `[]` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to add to every resource. | `map(string)` | `{}` | no |
| <a name="input_trusted_principal_arns"></a> [trusted\_principal\_arns](#input\_trusted\_principal\_arns) | IAM principals allowed to assume this role: the identity that runs infralens fixes (the MCP server or CLI). | `list(string)` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_policy_arn"></a> [policy\_arn](#output\_policy\_arn) | ARN of the remediation policy. |
| <a name="output_policy_json"></a> [policy\_json](#output\_policy\_json) | The policy document, for review. |
| <a name="output_role_arn"></a> [role\_arn](#output\_role\_arn) | ARN of the remediation role. Set it as INFRALENS\_FIX\_ROLE\_ARN where infralens runs. |
| <a name="output_write_actions"></a> [write\_actions](#output\_write\_actions) | The write actions this role allows. |
<!-- END_TF_DOCS -->

## Testing

```bash
tofu init -backend=false && tofu test   # offline, mocked AWS provider
```
