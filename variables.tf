variable "create_cluster" {
  description = "Create a new ECS cluster. Set false to configure Nitro Managed Instances on an existing cluster named by cluster_name."
  type        = bool
  default     = true
}

variable "cluster_name" {
  description = "Name of the ECS cluster and prefix for Managed Instances resources."
  type        = string
  default     = "nitro-sandbox-ecs"

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]{1,80}$", var.cluster_name))
    error_message = "cluster_name must contain 1-80 letters, numbers, hyphens, or underscores."
  }
}

variable "environment" {
  description = "Environment label applied to resources."
  type        = string
  default     = "dev"
}

variable "vpc_id" {
  description = "VPC containing the ECS Managed Instances subnets."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets with outbound access through NAT or the required VPC endpoints."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 1
    error_message = "Provide at least one subnet for ECS Managed Instances."
  }
}

variable "tags" {
  description = "Tags applied to supported AWS resources."
  type        = map(string)
  default     = {}
}
