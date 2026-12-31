output "cluster_id" {
  description = "ID of the ECS cluster configured for Nitro Sandbox Managed Instances."
  value       = local.cluster_id
}

output "cluster_name" {
  description = "Name of the ECS cluster configured for Nitro Sandbox Managed Instances."
  value       = local.cluster_name
}

output "capacity_provider_name" {
  description = "Name/identifier of the ECS Nitro Sandbox Managed Instances capacity provider."
  value       = aws_cloudcontrolapi_resource.capacity_provider.id
}

output "managed_instances_security_group_id" {
  description = "Security group attached to ECS Managed Instances."
  value       = aws_security_group.managed_instances.id
}

output "infrastructure_role_arn" {
  description = "IAM role ECS assumes to manage Managed Instances."
  value       = aws_iam_role.infrastructure.arn
}

output "instance_profile_arn" {
  description = "EC2 instance profile assigned to ECS Managed Instances."
  value       = aws_iam_instance_profile.instance.arn
}
