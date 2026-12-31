variable "workload_name" {
  description = "Unique name for this ECS sandbox task definition and service."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]{1,80}$", var.workload_name))
    error_message = "workload_name must contain 1-80 letters, numbers, hyphens, or underscores."
  }
}

variable "cluster_name" {
  description = "Name or ARN of the ECS cluster configured by the platform module."
  type        = string
}

variable "capacity_provider_name" {
  description = "Nitro Sandbox Managed Instances capacity provider created by the ECS platform module."
  type        = string
}

variable "vpc_id" {
  description = "VPC in which task ENIs run."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets for task ENIs with outbound access through NAT or required VPC endpoints."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 1
    error_message = "Provide at least one private subnet for task ENIs."
  }
}

variable "environment" {
  description = "Environment label applied to resources."
  type        = string
  default     = "dev"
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

variable "cpu_architecture" {
  description = "CPU architecture for the task."
  type        = string
  default     = "X86_64"

  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "cpu_architecture must be X86_64 or ARM64."
  }
}

variable "container_image" {
  description = "Container image to run inside the Nitro Sandbox."
  type        = string
  default     = "public.ecr.aws/docker/library/busybox:1.36.1"
}

variable "container_command" {
  description = "Optional command override. When null, the image default is used except the default busybox image runs a keepalive loop."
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
  description = "Create this workload's CloudWatch log group. Set false to reuse an existing group with the same name."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention in days."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags applied to supported AWS resources."
  type        = map(string)
  default     = {}
}
