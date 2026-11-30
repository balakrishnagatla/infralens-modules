# infralens-modules

Standard, reusable **OpenTofu** modules for [infralens](https://github.com/balakrishnagatla/infralens) and anyone who
wants safe, least-privilege cloud building blocks. One repository, one folder per module, each module versioned on
its own.

[![ci](https://github.com/balakrishnagatla/infralens-modules/actions/workflows/ci.yml/badge.svg)](https://github.com/balakrishnagatla/infralens-modules/actions/workflows/ci.yml)
![OpenTofu](https://img.shields.io/badge/OpenTofu-%E2%89%A51.6-blue)
![License](https://img.shields.io/badge/license-Apache--2.0-green)

## Modules

| Module | What it does | Latest |
| --- | --- | --- |
| [`aws-readonly-role`](modules/aws-readonly-role) | Least-privilege read-only IAM policy + role for infralens, with an explicit Deny on data reads | `aws-readonly-role/v0.1.0` |
| [`aws-remediation-role`](modules/aws-remediation-role) | The only write role: three reversible EC2 actions for fixes a person approved; never touches `infralens-protect` resources | `aws-remediation-role/v0.1.0` |

## Using a module

Pin a module to its own tag:

```hcl
module "infralens_readonly" {
  source = "git::https://github.com/balakrishnagatla/infralens-modules.git//modules/aws-readonly-role?ref=aws-readonly-role/v0.1.0"

  trusted_principal_arns = ["arn:aws:iam::123456789012:role/infralens-runner"]
}
```

## Quality bar for every module

- `tofu fmt`, `tofu validate`, `tflint` and an offline `tofu test` suite (mocked providers, no cloud account needed)
- Checkov security scan
- README with generated inputs/outputs, at least one example, and a changelog
- Third-party GitHub Actions pinned to commit SHAs

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Ideas for new modules are welcome as issues.

## License

[Apache-2.0](LICENSE)
