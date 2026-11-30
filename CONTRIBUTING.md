# Contributing

Thanks for helping! Every module in this repo follows the same standard.

## Module layout

```
modules/<cloud>-<purpose>/
├── main.tf  variables.tf  outputs.tf  versions.tf
├── README.md          # usage + generated inputs/outputs (terraform-docs)
├── CHANGELOG.md       # written by release-please
├── .tflint.hcl
├── examples/<name>/   # at least one runnable example
└── tests/*.tftest.hcl # offline `tofu test` with mock_provider
```

## Rules

- **OpenTofu first.** Code must run with `tofu` (>= 1.6). Stay compatible with Terraform syntax, but don't rely on
  Terraform-only features.
- **Least privilege and safe defaults.** Encryption on, public access off, read-only where possible.
- **Validate inputs** with `validation` blocks and give every variable and output a description.
- **No secrets** in code, examples or tests.

## Before you open a PR

```bash
tofu fmt -recursive
cd modules/<name> && tofu init -backend=false && tofu validate && tflint --init && tflint && tofu test
terraform-docs markdown table --lockfile=false --output-file README.md --output-mode inject .
```

## Versioning

Each module is versioned on its own with tags like `aws-readonly-role/v0.1.0`. Use
[Conventional Commits](https://www.conventionalcommits.org) in PR titles (`feat(<module>): ...`, `fix(<module>): ...`);
release-please opens the release PR and writes the changelog.
