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
