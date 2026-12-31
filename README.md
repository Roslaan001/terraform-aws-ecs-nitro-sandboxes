# Terraform AWS ECS Nitro Sandboxes

Terraform module that creates an Amazon ECS cluster (or attaches to an existing one with `create_cluster = false`) and runs tasks as AWS Nitro Sandboxes on ECS Managed Instances. The module uses the AWS Cloud Control API for the ECS task definition and capacity provider fields that are not yet available in the native AWS provider schema.

## What it creates

- ECS cluster with Container Insights (optional; set `create_cluster = false` to attach to an existing cluster)
- ECS Managed Instances capacity provider with Nitro Sandbox enabled
- Execution, task, infrastructure, and Managed Instances IAM roles
- A `MANAGED_INSTANCES` task definition with trusted execution enabled
- ECS service attached to that capacity provider
- Task security group and CloudWatch log group

The module expects a VPC and subnets with outbound connectivity. The included example creates a VPC with private subnets and a NAT gateway. NAT gateways incur hourly and data processing charges.

## Use the module

```hcl
module "ecs_sandbox" {
  source = "github.com/Roslaan001/terraform-aws-ecs-nitro-sandboxes"

  cluster_name       = "sandbox-ecs"
  environment        = "dev"
  vpc_id             = aws_vpc.sandbox.id
  private_subnet_ids = aws_subnet.private[*].id
  isolation_mode     = "ISOLATED_SANDBOX"
  desired_count      = 1
}
```

For an existing ECS cluster, set `create_cluster = false` and pass its name in `cluster_name`. For confidential mode, supply an ECS attestation policy envelope in `attestation_policy`. Review AWS requirements for confidential task policy creation and KMS attestation before using it with protected data.

## Run the example

Run Terraform from [`examples/ecs`](examples/ecs) with AWS credentials and an enabled ECS Managed Instances service quota. The example creates a VPC, NAT gateway, ECS cluster, capacity provider, and running Nitro Sandbox task. Review the plan and destroy the stack after validation.

```shell
terraform init
terraform plan
terraform apply
terraform destroy
```

The module uses `aws_cloudcontrolapi_resource` for `AWS::ECS::CapacityProvider` and `AWS::ECS::TaskDefinition`. AWS Cloud Control must support these resource types in the selected region.

## Inputs

| Name | Description | Type | Default | Required |
| --- | --- | --- | --- | :---: |
| `vpc_id` | VPC in which ECS Managed Instances and task ENIs run | `string` | n/a | yes |
| `private_subnet_ids` | Private subnets with outbound access through NAT or required VPC endpoints | `list(string)` | n/a | yes |
| `create_cluster` | Create a new ECS cluster (`false` attaches to an existing cluster named by `cluster_name`) | `bool` | `true` | no |
| `cluster_name` | Name of the ECS cluster and prefix for its service resources | `string` | `"nitro-sandbox-ecs"` | no |
| `environment` | Environment label applied to the resources | `string` | `"dev"` | no |
| `task_cpu` | Task CPU units | `string` | `"512"` | no |
| `task_memory` | Task memory in MiB | `string` | `"1024"` | no |
| `container_image` | Container image to run inside each Nitro Sandbox | `string` | `"public.ecr.aws/docker/library/busybox:1.36.1"` | no |
| `container_command` | Optional command override (when `null`, uses the image's default `CMD`, except the default busybox image runs a keepalive loop) | `list(string)` | `null` | no |
| `isolation_mode` | Task isolation mode (`ISOLATED_SANDBOX` or `CONFIDENTIAL_SANDBOX`) | `string` | `"ISOLATED_SANDBOX"` | no |
| `attestation_policy` | Base64-encoded ECS attestation policy envelope (required for `CONFIDENTIAL_SANDBOX`) | `string` | `null` | no |
| `desired_count` | Number of Nitro Sandbox tasks to keep running (`0`–`100`) | `number` | `1` | no |
| `wait_for_steady_state` | Wait until the ECS service reaches steady state during apply | `bool` | `true` | no |
| `create_log_group` | Create the `/aws/ecs/<cluster_name>` CloudWatch log group (`false` reuses an existing one) | `bool` | `true` | no |
| `log_retention_days` | CloudWatch Logs retention in days | `number` | `30` | no |
| `tags` | Tags applied to resources that support tagging | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| --- | --- |
| `cluster_id` | ID of the ECS cluster |
| `cluster_name` | Name of the ECS cluster |
| `capacity_provider_name` | Cluster-scoped ECS Managed Instances capacity provider with Nitro Sandbox enabled |
| `task_definition_arn` | ARN of the registered task definition with trusted execution configured |
| `service_name` | Name of the ECS service using the Nitro Sandbox task definition |
| `task_execution_role_arn` | ARN of the ECS task execution role |
| `task_role_arn` | ARN of the task role assumed by the sandbox workload |
| `infrastructure_role_arn` | ARN of the role ECS assumes to manage Managed Instances |
| `instance_profile_arn` | ARN of the Managed Instances EC2 instance profile |
| `security_group_id` | Security group attached to task ENIs and Managed Instances |
| `cloudwatch_log_group_name` | CloudWatch Logs group used by the task |

## Related repositories

- [ECS on EC2 Nitro Sandbox parent AMI](https://github.com/Roslaan001/aws-ecs-ec2-nitro-sandbox-ami) (for self-managed ECS on EC2)
- [Reusable EKS workload module](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandbox-workload)
- [EC2 Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-ec2-nitro-sandboxes)

## License

Apache 2.0. See [LICENSE](LICENSE) for details.
