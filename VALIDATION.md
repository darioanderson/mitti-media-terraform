# Validation record

Checked on December 2, 2026 using Terraform 1.14.0 on Windows and the HashiCorp AWS provider 6.74.0, pinned in `.terraform.lock.hcl`.

| Check | Result |
| --- | --- |
| `terraform fmt -check -recursive` | Passed |
| `terraform init -backend=false -input=false` | Passed; signed provider installed |
| `terraform validate` | Passed |
| `terraform test` | 5 passed, 0 failed |

Test runs: `secure_media_storage`, `reject_invalid_bucket_name`, `accept_max_length_bucket_name`, `reject_reserved_bucket_name`, and `reject_invalid_environment`.

All test runs used the mocked AWS provider. No real AWS credentials, real plan, cloud deployment, live traffic, or backend integration were tested. The local Terraform executable archive was checked against HashiCorp's published SHA-256 checksum before execution.

The GitHub workflow repeats formatting, initialization, validation, and mock tests on Linux. Its current status is available in the repository's Actions tab.
