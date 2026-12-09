# Changelog

## [0.3.0](https://github.com/balakrishnagatla/infralens-modules/compare/aws-readonly-role/v0.2.0...aws-readonly-role/v0.3.0) (2026-12-09)


### Features

* **aws-readonly-role:** allow cloudwatch:GetMetricData ([#11](https://github.com/balakrishnagatla/infralens-modules/issues/11)) ([6ece010](https://github.com/balakrishnagatla/infralens-modules/commit/6ece01018062003b92ba817b04eb4d91b53f9c7b))
* **aws-readonly-role:** optional Cost Explorer read access ([#6](https://github.com/balakrishnagatla/infralens-modules/issues/6)) ([6a1b79d](https://github.com/balakrishnagatla/infralens-modules/commit/6a1b79d03e6f5f58a834bccbcc817df6fb288d9a))
* **aws-readonly-role:** organization read and multi-account example ([#8](https://github.com/balakrishnagatla/infralens-modules/issues/8)) ([bb35a9b](https://github.com/balakrishnagatla/infralens-modules/commit/bb35a9bfc355ac7656001b66ad1340cee7a19f3e))
* IAM for top AWS cost drivers (v0.12) ([#9](https://github.com/balakrishnagatla/infralens-modules/issues/9)) ([d026ad9](https://github.com/balakrishnagatla/infralens-modules/commit/d026ad9b79ebbd9c2366cb205c48a1a435b893af))


### Bug Fixes

* external_id works on OpenTofu 1.6-1.8 ([#12](https://github.com/balakrishnagatla/infralens-modules/issues/12)) ([a21fbe3](https://github.com/balakrishnagatla/infralens-modules/commit/a21fbe38c1c03e4eada2cede9160b67f4bdf803f))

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
