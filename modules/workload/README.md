# ECS Nitro Sandbox Workload Module

Deploys one task definition and ECS service on an ECS Nitro Sandbox Managed Instances capacity provider created by the [platform module](../../README.md). Each workload gets its own task and execution roles, task security group, and CloudWatch log group.

```hcl
module "worker" {
  source  = "Roslaan001/ecs-nitro-sandboxes/aws//modules/workload"
  version = "0.2.1"

  workload_name          = "worker"
  cluster_name           = module.ecs_platform.cluster_name
  capacity_provider_name = module.ecs_platform.capacity_provider_name
  vpc_id                 = aws_vpc.sandbox.id
  private_subnet_ids     = aws_subnet.private[*].id
  isolation_mode         = "ISOLATED_SANDBOX"
  container_image        = "public.ecr.aws/docker/library/busybox:1.36.1"
  desired_count          = 1
}
```

For confidential tasks, set `isolation_mode = "CONFIDENTIAL_SANDBOX"` and supply the base64-encoded ECS attestation policy envelope in `attestation_policy`.

## Requirements

| Name | Version |
| --- | --- |
| `terraform` | `>= 1.6.0` |
| `aws` | `>= 6.0.0` |

## Providers

| Name | Version |
| --- | --- |
| `aws` | `>= 6.0.0` |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `workload_name` | Unique task definition and service name | `string` | n/a | yes |
| `cluster_name` | ECS cluster created/configured by the platform module | `string` | n/a | yes |
| `capacity_provider_name` | Nitro Managed Instances capacity provider | `string` | n/a | yes |
| `vpc_id` | VPC in which task ENIs run | `string` | n/a | yes |
| `private_subnet_ids` | Private task ENI subnets | `list(string)` | n/a | yes |
| `environment` | Environment label | `string` | `"dev"` | no |
| `task_cpu` | Task CPU units | `string` | `"512"` | no |
| `task_memory` | Task memory in MiB | `string` | `"1024"` | no |
| `cpu_architecture` | `X86_64` or `ARM64` | `string` | `"X86_64"` | no |
| `container_image` | Image to run in the sandbox | `string` | BusyBox 1.36.1 | no |
| `container_command` | Optional container command override | `list(string)` | `null` | no |
| `isolation_mode` | `ISOLATED_SANDBOX` or `CONFIDENTIAL_SANDBOX` | `string` | `"ISOLATED_SANDBOX"` | no |
| `attestation_policy` | Base64 ECS attestation policy, required for confidential mode | `string` | `null` | no |
| `desired_count` | Number of tasks | `number` | `1` | no |
| `wait_for_steady_state` | Wait for the ECS service to stabilize | `bool` | `true` | no |
| `create_log_group` | Create this workload's log group | `bool` | `true` | no |
| `log_retention_days` | Log retention in days | `number` | `30` | no |
| `tags` | Tags applied to supported resources | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `task_definition_arn` | Nitro Sandbox task definition ARN |
| `service_name` | ECS service name |
| `task_execution_role_arn` | Task execution role ARN |
| `task_role_arn` | Task role ARN |
| `security_group_id` | Task ENI security group ID |
| `cloudwatch_log_group_name` | Task log group name |

## License

Apache 2.0. See [LICENSE](../../LICENSE).
