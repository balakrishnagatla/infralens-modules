# Changelog

## [0.2.0](https://github.com/balakrishnagatla/infralens-modules/compare/aws-readonly-role/v0.1.0...aws-readonly-role/v0.2.0) (2026-11-30)


### Features

* **aws-readonly-role:** list-only inventory permissions for the cloud exit report ([#3](https://github.com/balakrishnagatla/infralens-modules/issues/3)) ([6027898](https://github.com/balakrishnagatla/infralens-modules/commit/6027898676ac961affa6e792bd905dac451a90e8))

## 0.1.0 (2026-11-29)

### Features

* Read-only IAM policy for infralens (EC2, RDS, CloudWatch, CloudWatch Logs, CloudTrail) with an explicit Deny
  for data reads and an exceptions list for infralens's own secret and state bucket.
* Optional role trusting IAM principals (with external ID) and/or AWS services.
* Input validation that keeps `additional_actions` read-only.
* Offline `tofu test` suite with a mocked AWS provider.
