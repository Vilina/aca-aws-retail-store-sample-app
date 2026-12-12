variable "region" {
  type        = string
  default     = "eu-central-1"
  description = "AWS region for the state bucket, ECR repositories and IAM resources."
}

variable "name" {
  type        = string
  default     = "retail-store"
  description = "Prefix for resource names."
}

variable "github_repository" {
  type        = string
  default     = "Vilina/aca-aws-retail-store-sample-app"
  description = "GitHub repository (owner/name) allowed to assume the CI roles."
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
