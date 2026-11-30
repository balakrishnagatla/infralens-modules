# Changelog

## 0.1.0 (2026-11-29)

### Features

* Read-only IAM policy for infralens (EC2, RDS, CloudWatch, CloudWatch Logs, CloudTrail) with an explicit Deny
  for data reads and an exceptions list for infralens's own secret and state bucket.
* Optional role trusting IAM principals (with external ID) and/or AWS services.
* Input validation that keeps `additional_actions` read-only.
* Offline `tofu test` suite with a mocked AWS provider.
