output "cluster_id" {
  description = "ID of the ECS cluster."
  value       = aws_ecs_cluster.this.id
}

output "cluster_name" {
  description = "Name of the ECS cluster."
  value       = aws_ecs_cluster.this.name
}

output "capacity_provider_name" {
  description = "Cluster-scoped ECS Managed Instances capacity provider with Nitro Sandbox enabled."
  value       = aws_cloudcontrolapi_resource.capacity_provider.id
}

output "task_definition_arn" {
  description = "ARN of the registered task definition with trusted execution configured."
  value       = aws_cloudcontrolapi_resource.task_definition.id
}

output "service_name" {
  description = "Name of the ECS service using the Nitro Sandbox task definition."
  value       = aws_ecs_service.this.name
}

output "task_execution_role_arn" {
  description = "ARN of the ECS task execution role."
  value       = aws_iam_role.execution.arn
}

output "task_role_arn" {
  description = "ARN of the task role assumed by the sandbox workload."
  value       = aws_iam_role.task.arn
}

output "infrastructure_role_arn" {
  description = "ARN of the role ECS assumes to manage Managed Instances."
  value       = aws_iam_role.infrastructure.arn
}

output "instance_profile_arn" {
  description = "ARN of the Managed Instances EC2 instance profile."
  value       = aws_iam_instance_profile.instance.arn
}

output "security_group_id" {
  description = "Security group attached to task ENIs and Managed Instances."
  value       = aws_security_group.tasks.id
}

output "cloudwatch_log_group_name" {
  description = "CloudWatch Logs group used by the task."
  value       = aws_cloudwatch_log_group.this.name
}
