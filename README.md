# Terraform AWS ECS Nitro Sandbox

Terraform module and runnable example for an ECS sandbox environment.

## Status

This is an early implementation. The current example creates a conventional ECS EC2 task. It does **not** yet run the task in a Nitro Sandbox: the service uses the EC2 launch type, and the Nitro task definition is an optional Cloud Control API resource that is disabled by default. Do not treat this as an end-to-end Nitro Sandbox deployment yet.

The remaining work is to use ECS Managed Instances, enable Nitro Enclaves on its capacity provider, register a task with `trusted_execution_configuration`, and have the service use that task. The AWS provider support is being tracked in [hashicorp/terraform-provider-aws#50875](https://github.com/hashicorp/terraform-provider-aws/issues/50875).

## Use the module

The module expects an existing VPC and private subnets. See [`examples/ecs`](examples/ecs) for a small VPC-backed configuration.

```hcl
module "ecs_sandbox" {
  source = "github.com/Roslaan001/terraform-aws-ecs-nitro-sandboxes"

  cluster_name       = "sandbox-ecs"
  environment        = "dev"
  vpc_id             = aws_vpc.sandbox.id
  private_subnet_ids = aws_subnet.private[*].id
}
```

Run Terraform from `examples/ecs` after configuring AWS credentials. Review the plan before applying; the example provisions billable AWS infrastructure. Destroy the stack when finished.

## Related repositories

- [Reusable EKS workload module](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandbox-workload)
- [EKS Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandboxes)
- [EC2 Nitro Sandboxes](https://github.com/Roslaan001/terraform-aws-ec2-nitro-sandboxes)

These repos share the Nitro Sandbox project, but each module owns its service-specific infrastructure and lifecycle.
