# Terraform AWS ECS Nitro Sandboxes

Creates an Amazon ECS cluster and configures an AWS Nitro Sandbox Managed Instances capacity provider. The cluster platform module also works with an existing ECS cluster. Deploy tasks and services with the [`modules/workload`](modules/workload) submodule.

## Usage

```hcl
module "ecs_platform" {
  source  = "Roslaan001/ecs-nitro-sandboxes/aws"
  version = "0.2.1"

  cluster_name       = "sandbox-ecs"
  vpc_id             = aws_vpc.sandbox.id
  private_subnet_ids = aws_subnet.private[*].id
}
```

The module creates the cluster by default. To configure Nitro Sandbox capacity on an existing ECS cluster, set `create_cluster = false` and pass its name. The VPC and subnets must have outbound connectivity through NAT or the required VPC endpoints.

## Requirements

| Name | Version |
| --- | --- |
| `terraform` | `>= 1.6.0` |
| `aws` | `>= 6.0.0` |

## Providers

| Name | Version |
| --- | --- |
| `aws` | `>= 6.0.0` |

## Outputs

| Name | Description |
|------|-------------|
| `cluster_id` | ECS cluster ID |
| `cluster_name` | ECS cluster name |
| `capacity_provider_name` | Nitro Sandbox Managed Instances capacity provider |
| `managed_instances_security_group_id` | Security group attached to Managed Instances |
| `infrastructure_role_arn` | ECS Managed Instances infrastructure role |
| `instance_profile_arn` | Managed Instances EC2 instance profile |

## Add workloads

The separate workload module consumes the cluster and capacity provider created here:

```hcl
module "worker" {
  source  = "Roslaan001/ecs-nitro-sandboxes/aws//modules/workload"
  version = "0.2.1"

  workload_name          = "worker"
  cluster_name           = module.ecs_platform.cluster_name
  capacity_provider_name = module.ecs_platform.capacity_provider_name
  vpc_id                 = aws_vpc.sandbox.id
  private_subnet_ids     = aws_subnet.private[*].id
  container_image        = "public.ecr.aws/docker/library/busybox:1.36.1"
}
```

See [`modules/workload/README.md`](modules/workload/README.md) for the full workload interface. [`examples/ecs`](examples/ecs) creates a VPC, cluster platform, and sample task/service.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `cluster_name` | ECS cluster name | `string` | `"nitro-sandbox-ecs"` | no |
| `create_cluster` | Create a new cluster; false uses an existing cluster with this name | `bool` | `true` | no |
| `environment` | Environment label | `string` | `"dev"` | no |
| `vpc_id` | VPC containing Managed Instances subnets | `string` | n/a | yes |
| `private_subnet_ids` | Private subnets with outbound AWS service access | `list(string)` | n/a | yes |
| `tags` | Tags applied to supported resources | `map(string)` | `{}` | no |

## License

Apache 2.0. See [LICENSE](LICENSE).

## Related AWS Nitro Sandboxes Repositories

| Repository | Purpose |
| --- | --- |
| [`terraform-aws-eks-nitro-sandboxes`](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandboxes) ([Terraform Registry `v0.2.1`](https://registry.terraform.io/modules/Roslaan001/eks-nitro-sandboxes/aws/latest)) | Reusable Terraform module for EKS Auto Mode cluster creation and Nitro Sandbox workloads |
| [`terraform-aws-eks-nitro-sandboxes-blueprint`](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandboxes-blueprint) | End-to-end EKS Auto Mode production blueprint with VPC, Cedar policy, KMS attestation, and startup benchmark |
| [`terraform-aws-ec2-nitro-sandboxes`](https://github.com/Roslaan001/terraform-aws-ec2-nitro-sandboxes) | Terraform module for EC2 Nitro Sandbox parent hosts with Firecracker and a boot-time memory pool |
| [`aws-eks-nitro-sandbox-ami`](https://github.com/Roslaan001/aws-eks-nitro-sandbox-ami) | Versioned EKS Nitro Sandbox AMI builder for managed and self-managed node groups |
| [`aws-ecs-ec2-nitro-sandbox-ami`](https://github.com/Roslaan001/aws-ecs-ec2-nitro-sandbox-ami) | Amazon ECS on self-managed EC2 Nitro Sandbox parent AMI builder |
| [`aws-ec2-nitro-sandbox-ami`](https://github.com/Roslaan001/aws-ec2-nitro-sandbox-ami) | Amazon EC2 Nitro Sandbox parent AMI builder |
