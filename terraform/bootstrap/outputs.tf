output "state_bucket" {
  description = "S3 bucket for the main stack's Terraform state."
  value       = aws_s3_bucket.state.id
}

output "ecr_repository_urls" {
  description = "Image repository URL per service."
  value       = { for name, repo in aws_ecr_repository.service : name => repo.repository_url }
}

output "ci_role_arns" {
  description = "ARN of each GitHub Actions role."
  value       = { for name, role in aws_iam_role.ci : name => role.arn }
}

output "certificate_arn" {
  description = "Validated ACM certificate for the store's load balancer."
  value       = aws_acm_certificate_validation.this.certificate_arn
}
