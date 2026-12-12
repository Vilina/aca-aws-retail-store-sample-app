variable "region" {
  type        = string
  description = "AWS region for the state bucket, ECR repositories and IAM resources."
}

variable "name" {
  type        = string
  default     = "retail-store"
  description = "Prefix for resource names."
}

variable "github_subject_prefix" {
  type        = string
  description = "Start of the OIDC sub claim for the repository allowed to assume the CI roles. GitHub reports it: gh api repos/OWNER/REPO/actions/oidc/customization/sub --jq .sub_claim_prefix"
}

variable "services" {
  type        = set(string)
  default     = ["ui", "catalog", "cart", "checkout", "orders"]
  description = "Services that each get an ECR repository."
}

variable "cluster_name" {
  type        = string
  default     = "retail-store"
  description = "Name of the EKS cluster the main stack creates. The deploy role is scoped to it."
}

variable "hosted_zone_name" {
  type        = string
  description = "Existing public Route 53 zone."
}

variable "domain_name" {
  type        = string
  description = "Address of the store, inside the hosted zone."
}
