output "bucket_name" {
  description = "Use as S3_BUCKET in the backend environment."
  value       = aws_s3_bucket.media.id
}

output "aws_region" {
  description = "Use as S3_REGION in the backend environment."
  value       = var.aws_region
}

output "media_base_url" {
  description = "Use as S3_PUBLIC_BASE_URL; images under products/ are publicly readable through this CDN."
  value       = "https://${aws_cloudfront_distribution.media.domain_name}"
}

output "uploader_policy_arn" {
  description = "Attach to the backend workload's existing IAM role."
  value       = aws_iam_policy.uploader.arn
}
