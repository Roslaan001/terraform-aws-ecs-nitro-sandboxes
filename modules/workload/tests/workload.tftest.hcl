mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { name = "us-east-1", region = "us-east-1" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/mock", name = "mock" }
  }
  mock_resource "aws_security_group" {
    defaults = { id = "sg-0123456789abcdef0" }
  }
  mock_resource "aws_cloudcontrolapi_resource" {
    defaults = { id = "task-definition-arn", properties = "{}" }
  }
}

run "creates_isolated_sandbox_workload" {
  command = apply
  variables {
    workload_name          = "worker"
    cluster_name           = "nitro-test"
    capacity_provider_name = "nitro-test-nitro"
    vpc_id                 = "vpc-12345678"
    private_subnet_ids     = ["subnet-12345678"]
  }

  assert {
    condition     = jsondecode(aws_cloudcontrolapi_resource.task_definition.desired_state).RequiresCompatibilities == ["MANAGED_INSTANCES"] && jsondecode(aws_cloudcontrolapi_resource.task_definition.desired_state).TrustedExecutionConfiguration.IsolationMode == "ISOLATED_SANDBOX"
    error_message = "The task definition must use Managed Instances and isolated sandbox trusted execution."
  }

  assert {
    condition     = aws_ecs_service.this.cluster == "nitro-test" && contains([for strategy in aws_ecs_service.this.capacity_provider_strategy : strategy.capacity_provider], "nitro-test-nitro")
    error_message = "The service must consume the cluster and Nitro capacity provider passed by the platform module."
  }
}

run "confidential_mode_requires_attestation_policy" {
  command = plan
  variables {
    workload_name          = "confidential-worker"
    cluster_name           = "nitro-test"
    capacity_provider_name = "nitro-test-nitro"
    vpc_id                 = "vpc-12345678"
    private_subnet_ids     = ["subnet-12345678"]
    isolation_mode         = "CONFIDENTIAL_SANDBOX"
  }
  expect_failures = [aws_cloudcontrolapi_resource.task_definition]
}

run "confidential_mode_configures_attestation" {
  command = apply
  variables {
    workload_name          = "confidential-worker"
    cluster_name           = "nitro-test"
    capacity_provider_name = "nitro-test-nitro"
    vpc_id                 = "vpc-12345678"
    private_subnet_ids     = ["subnet-12345678"]
    isolation_mode         = "CONFIDENTIAL_SANDBOX"
    attestation_policy     = "dGVzdC1hdHRlc3RhdGlvbi1wb2xpY3k="
  }
  assert {
    condition     = jsondecode(aws_cloudcontrolapi_resource.task_definition.desired_state).TrustedExecutionConfiguration.AttestationPolicy == "dGVzdC1hdHRlc3RhdGlvbi1wb2xpY3k="
    error_message = "Confidential task definitions must pass the attestation policy envelope."
  }
}

run "custom_image_respects_container_command" {
  command = apply
  variables {
    workload_name          = "custom-worker"
    cluster_name           = "nitro-test"
    capacity_provider_name = "nitro-test-nitro"
    vpc_id                 = "vpc-12345678"
    private_subnet_ids     = ["subnet-12345678"]
    container_image        = "public.ecr.aws/nginx/nginx-unprivileged:alpine"
  }
  assert {
    condition     = !contains(keys(jsondecode(aws_cloudcontrolapi_resource.task_definition.desired_state).ContainerDefinitions[0]), "Command")
    error_message = "Custom container images must not have their default CMD overridden when container_command is unset."
  }
}
