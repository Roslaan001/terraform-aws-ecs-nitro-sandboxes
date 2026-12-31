output "task_definition_arn" {
  description = "ARN of the registered Nitro Sandbox task definition."
  value       = aws_cloudcontrolapi_resource.task_definition.id
}

output "service_name" {
  description = "Name of the ECS service for this workload."
  value       = aws_ecs_service.this.name
}

output "task_execution_role_arn" {
  description = "ARN of the task execution role used for image pulls and logs."
  value       = aws_iam_role.execution.arn
}

output "task_role_arn" {
  description = "ARN of the role assumed by the sandboxed task."
  value       = aws_iam_role.task.arn
}

output "security_group_id" {
  description = "Security group attached to this workload's task ENIs."
  value       = aws_security_group.tasks.id
}

output "cloudwatch_log_group_name" {
  description = "CloudWatch Logs group used by the task."
  value       = local.log_group_name
}
