# Mitti Media — Terraform on AWS

An original infrastructure-as-code learning project for the product-image storage used by Mitti & More. It defines private Amazon S3 storage, a CloudFront image CDN, and a narrowly scoped backend upload policy.

**Status:** AI-assisted implementation; not deployed to AWS. Mock tests validate configuration behavior, not live AWS provisioning. This repository is not a certification or evidence of previous cloud deployment experience.

## Design

```text
Backend workload -- IAM role: PutObject(products/*) --> private S3 bucket
Browser --------- HTTPS --> CloudFront -- signed origin request --> S3 products/*
```

- S3 public access is blocked and ACLs are disabled.
- Objects receive AES256 server-side encryption; bucket versioning is enabled.
- A bucket policy rejects non-TLS access and grants product-image reads to this CloudFront distribution only.
- CloudFront redirects HTTP viewers to HTTPS and signs origin requests using Origin Access Control.
- The upload policy permits only `s3:PutObject` under `products/`. This project creates no users, access keys, or role trust relationships.
- `force_destroy = false` prevents Terraform from automatically emptying a populated bucket during deletion. It does not prevent deletion of an empty bucket.

Images placed under `products/` are public through CloudFront. Do not upload private documents, personal records, or credentials there. Versioning retains previous versions and adds storage costs; no retention/expiration rule is enabled automatically.

## Validate without an AWS account

Use Terraform 1.14 or newer (below 2.0). Run from this directory:

```sh
terraform fmt -check -recursive
terraform init -backend=false -input=false -lockfile=readonly
terraform validate
terraform test
```

Initialization downloads the AWS provider from the Terraform Registry and needs internet access. Every test uses `mock_provider "aws"`; tests do not use real AWS credentials or create cloud resources. The test file's `command = apply` applies against the mock only. The GitHub workflow runs these same checks and has no AWS credentials.

The tests cover encryption, versioning, public-access blocking, ACL ownership, TLS, distribution-scoped reads, least-privilege uploads, backend outputs, invalid bucket names, and invalid environments.

## Optional real deployment

No real deployment has been performed for this repository. S3 and CloudFront usage can incur charges. Deployment requires an AWS account and explicit review of the planned resources.

1. Authenticate using your approved AWS SSO/profile or workload-role workflow. Never put credentials in Terraform variables or Git.
2. Copy `terraform.tfvars.example` to `terraform.tfvars` and choose a globally unique bucket name.
3. Run `terraform plan -out=media.tfplan` and review it. A plan is not proof that AWS will accept all resource operations.
4. If you decide to provision the resources, run `terraform apply media.tfplan`.
5. Attach the output upload policy to the backend's existing workload IAM role through your normal access-management process.

State is local by default and excluded from Git. Configure an access-controlled, encrypted remote backend with locking before team use. Local state and saved plans may contain sensitive values.

## Backend integration

The Python production version of Mitti & More uses `boto3` to upload UUID-named images under `products/YYYY/MM/`. Configure it from Terraform outputs:

| Backend setting | Terraform output |
| --- | --- |
| `S3_BUCKET` | `bucket_name` |
| `S3_REGION` | `aws_region` |
| `S3_PUBLIC_BASE_URL` | `media_base_url` |

Leave the custom `S3_ENDPOINT_URL` unset for AWS. Use the AWS SDK's role-based credential chain. This repository does not change the backend or prove end-to-end integration. CloudFront's default domain/certificate is used; custom domains, DNS, WAF, logging, and role provisioning are outside this small project's scope.

## Cleanup

If you later deploy, disable dependent workloads, remove all object versions and delete markers only after deciding what to retain, then review `terraform plan -destroy` before deleting resources. Never delete the state file as a substitute for destroying resources. CloudFront changes and deletion can take time.

## Learning notes

- **Provider:** the AWS plugin Terraform uses to manage resources.
- **Resource:** one infrastructure object or its configuration.
- **Plan:** a proposed set of changes, which must be reviewed before apply.
- **State:** Terraform's record connecting configuration to managed infrastructure.
- **Mock test:** a check of configuration logic with simulated provider responses.

Before describing this as your own working knowledge, review the files and be able to explain why public bucket access is blocked while CDN reads still work, why the upload policy cannot read/delete files, and what mocks cannot verify.

## References

- [Terraform provider mocking](https://developer.hashicorp.com/terraform/language/tests/mocking)
- [AWS provider: S3 encryption](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration)
- [AWS: restrict S3 access with CloudFront OAC](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-restricting-access-to-s3.html)

The configuration was written for this project, rather than copied from another repository. Third-party Terraform and AWS tooling retain their own licenses.
