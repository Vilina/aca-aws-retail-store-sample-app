variable "region" {
  type        = string
  description = "AWS region."
}

variable "name" {
  type        = string
  default     = "retail-store"
  description = "Prefix for resource names."
}

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "Address range of the VPC."
}

variable "enable_nat" {
  type        = bool
  default     = true
  description = "Give private subnets outbound internet access through one NAT gateway."
}

variable "cluster_name" {
  type        = string
  default     = "retail-store"
  description = "EKS cluster name. Must match bootstrap, which scopes the deploy role to it."
}

variable "kubernetes_version" {
  type        = string
  default     = "1.37"
  description = "Kubernetes version of the cluster."
}

variable "public_access_cidrs" {
  type        = list(string)
  default     = ["0.0.0.0/0"]
  description = "Addresses that may reach the public API endpoint. GitHub runners need it open."
}

variable "namespace" {
  type        = string
  default     = "retail"
  description = "Kubernetes namespace of the store."
}

variable "admin_principal_arns" {
  type        = set(string)
  default     = []
  description = "IAM users or roles that get cluster admin."
}

variable "domain_name" {
  type        = string
  description = "Public name of the store. Its parent domain is the Route 53 hosted zone."

  # An unset repository variable arrives as "", which would otherwise plan without an error.
  validation {
    condition     = length(split(".", var.domain_name)) > 2
    error_message = "domain_name must be a subdomain such as store.example.com. In CI, set the DOMAIN_NAME repository variable."
  }
}
