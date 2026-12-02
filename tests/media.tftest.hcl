# Every run uses a mocked AWS provider: no AWS account, credentials, or API calls.
mock_provider "aws" {
  mock_resource "aws_s3_bucket" {
    defaults = {
      id                          = "mitti-media-test-123"
      arn                         = "arn:aws:s3:::mitti-media-test-123"
      bucket_regional_domain_name = "mitti-media-test-123.s3.ap-south-1.amazonaws.com"
    }
  }
  mock_resource "aws_cloudfront_distribution" {
    defaults = {
      arn         = "arn:aws:cloudfront::123456789012:distribution/TEST"
      domain_name = "test.cloudfront.net"
    }
  }
}

variables {
  bucket_name = "mitti-media-test-123"
}

run "secure_media_storage" {
  command = apply

  assert {
    condition = (
      aws_s3_bucket_public_access_block.media.block_public_acls &&
      aws_s3_bucket_public_access_block.media.block_public_policy &&
      aws_s3_bucket_public_access_block.media.ignore_public_acls &&
      aws_s3_bucket_public_access_block.media.restrict_public_buckets
    )
    error_message = "All four S3 public access protections must remain enabled."
  }
  assert {
    condition     = one(aws_s3_bucket_versioning.media.versioning_configuration).status == "Enabled" && !aws_s3_bucket.media.force_destroy
    error_message = "Versioning must be enabled and force-destroy must be disabled."
  }
  assert {
    condition     = one(one(aws_s3_bucket_server_side_encryption_configuration.media.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256"
    error_message = "Default encryption must use AES256."
  }
  assert {
    condition     = one(aws_s3_bucket_ownership_controls.media.rule).object_ownership == "BucketOwnerEnforced"
    error_message = "S3 ACLs must be disabled."
  }
  assert {
    condition     = one(aws_cloudfront_distribution.media.default_cache_behavior).viewer_protocol_policy == "redirect-to-https" && aws_cloudfront_origin_access_control.media.signing_behavior == "always"
    error_message = "Viewer requests must redirect to HTTPS and origin requests must be signed."
  }
  assert {
    condition = (
      jsondecode(aws_s3_bucket_policy.media.policy).Statement[0].Effect == "Deny" &&
      jsondecode(aws_s3_bucket_policy.media.policy).Statement[0].Condition.Bool["aws:SecureTransport"] == "false" &&
      jsondecode(aws_s3_bucket_policy.media.policy).Statement[1].Principal.Service == "cloudfront.amazonaws.com" &&
      jsondecode(aws_s3_bucket_policy.media.policy).Statement[1].Condition.StringEquals["AWS:SourceArn"] == aws_cloudfront_distribution.media.arn &&
      jsondecode(aws_s3_bucket_policy.media.policy).Statement[1].Resource == "${aws_s3_bucket.media.arn}/products/*"
    )
    error_message = "Bucket policy must deny HTTP and scope CDN reads to this distribution and products/."
  }
  assert {
    condition = (
      jsondecode(aws_iam_policy.uploader.policy).Statement[0].Action == ["s3:PutObject"] &&
      jsondecode(aws_iam_policy.uploader.policy).Statement[0].Resource == "${aws_s3_bucket.media.arn}/products/*" &&
      length(jsondecode(aws_iam_policy.uploader.policy).Statement) == 1
    )
    error_message = "Uploader must have only PutObject permission under products/."
  }
  assert {
    condition     = output.media_base_url == "https://test.cloudfront.net" && output.aws_region == "ap-south-1"
    error_message = "Outputs must provide usable backend configuration."
  }
}

run "reject_invalid_bucket_name" {
  command = plan
  variables {
    bucket_name = "INVALID Bucket"
  }
  expect_failures = [var.bucket_name]
}

run "accept_max_length_bucket_name" {
  command = plan
  variables {
    bucket_name = join("", [for i in range(63) : "a"])
  }
  assert {
    condition     = length(aws_cloudfront_origin_access_control.media.name) <= 64
    error_message = "OAC names must fit AWS limits even when the bucket name is long."
  }
}

run "reject_reserved_bucket_name" {
  command = plan
  variables {
    bucket_name = "amzn-s3-demo-mitti-media"
  }
  expect_failures = [var.bucket_name]
}

run "reject_invalid_environment" {
  command = plan
  variables {
    environment = "prodution"
  }
  expect_failures = [var.environment]
}
