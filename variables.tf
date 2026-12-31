variable "create_cluster" {
  description = "Create a new ECS cluster. Set to false to attach the Nitro Sandbox capacity provider and service to an existing cluster named by cluster_name."
  type        = bool
  default     = true
}

variable "cluster_name" {
  description = "Name of the ECS cluster and prefix for its service resources."
  type        = string
  default     = "nitro-sandbox-ecs"

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]{1,80}$", var.cluster_name))
    error_message = "cluster_name must contain 1-80 letters, numbers, hyphens, or underscores."
  }
}

variable "environment" {
  description = "Environment label applied to the resources."
  type        = string
  default     = "dev"
}

variable "vpc_id" {
  description = "VPC in which ECS Managed Instances and task ENIs run."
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

variable "task_cpu" {
  description = "Task CPU units."
  type        = string
  default     = "512"
}

variable "task_memory" {
  description = "Task memory in MiB."
  type        = string
  default     = "1024"
}

variable "container_image" {
  description = "Container image to run inside each Nitro Sandbox."
  type        = string
  default     = "public.ecr.aws/docker/library/busybox:1.36.1"
}

variable "container_command" {
  description = "Optional command override for the container. When null, the image's default CMD is used (except for the default busybox image, which runs a keepalive sleep loop)."
  type        = list(string)
  default     = null
}

variable "isolation_mode" {
  description = "Task isolation mode supported by ECS Managed Instances."
  type        = string
  default     = "ISOLATED_SANDBOX"

  validation {
    condition     = contains(["ISOLATED_SANDBOX", "CONFIDENTIAL_SANDBOX"], var.isolation_mode)
    error_message = "isolation_mode must be ISOLATED_SANDBOX or CONFIDENTIAL_SANDBOX."
  }
}

variable "attestation_policy" {
  description = "Base64-encoded ECS attestation policy envelope, required for CONFIDENTIAL_SANDBOX."
  type        = string
  default     = null
  sensitive   = true
}

variable "desired_count" {
  description = "Number of Nitro Sandbox tasks to keep running."
  type        = number
  default     = 1

  validation {
    condition     = var.desired_count >= 0 && var.desired_count <= 100
    error_message = "desired_count must be between 0 and 100."
  }
}

variable "wait_for_steady_state" {
  description = "Wait until the ECS service reaches steady state during apply."
  type        = bool
  default     = true
}

variable "create_log_group" {
  description = "Create the /aws/ecs/<cluster_name> CloudWatch log group. Set to false when attaching to an existing cluster that already owns that log group."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention in days."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags applied to the resources that support tagging."
  type        = map(string)
  default     = {}
}
