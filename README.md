# Terraform AWS ECS Nitro Sandboxes

Terraform module that creates an Amazon ECS cluster and runs tasks as AWS Nitro Sandboxes on ECS Managed Instances. The module uses the AWS Cloud Control API for the ECS task definition and capacity provider fields that are not yet available in the native AWS provider schema.

## What it creates

- ECS cluster with Container Insights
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

For confidential mode, supply an ECS attestation policy envelope in `attestation_policy`. Review AWS requirements for confidential task policy creation and KMS attestation before using it with protected data.

## Run the example

Run Terraform from [`examples/ecs`](examples/ecs) with AWS credentials and an enabled ECS Managed Instances service quota. The example creates a VPC, NAT gateway, ECS cluster, capacity provider, and running Nitro Sandbox task. Review the plan and destroy the stack after validation.

```shell
terraform init
terraform plan
terraform apply
terraform destroy
```

The module uses `aws_cloudcontrolapi_resource` for `AWS::ECS::CapacityProvider` and `AWS::ECS::TaskDefinition`. AWS Cloud Control must support these resource types in the selected region.

## Related repositories

- [Reusable EKS workload module](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandbox-workload)
- [EKS Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandboxes)
- [EC2 Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-ec2-nitro-sandboxes)
