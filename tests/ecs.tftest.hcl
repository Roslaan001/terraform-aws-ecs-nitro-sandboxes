mock_provider "aws" {
  mock_data "aws_region" {
    defaults = {
      name   = "us-east-1"
      region = "us-east-1"
    }
  }

  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_data "aws_ecs_cluster" {
    defaults = {
      id  = "arn:aws:ecs:us-east-1:123456789012:cluster/existing-ecs"
      arn = "arn:aws:ecs:us-east-1:123456789012:cluster/existing-ecs"
    }
  }

  mock_resource "aws_cloudcontrolapi_resource" {
    defaults = {
      id         = "mock-capacity-provider-or-task-definition"
      properties = "{}"
    }
  }
}

run "isolated_service_uses_nitro_managed_instances" {
  command = apply

  variables {
    cluster_name       = "nitro-test"
    vpc_id             = "vpc-12345678"
    private_subnet_ids = ["subnet-12345678"]
  }

  assert {
    condition     = jsondecode(aws_cloudcontrolapi_resource.capacity_provider.desired_state).ManagedInstancesProvider.InstanceLaunchTemplate.NitroEnclavesEnabled == true
    error_message = "The ECS Managed Instances capacity provider must enable Nitro Sandbox."
  }

  assert {
    condition     = jsondecode(aws_cloudcontrolapi_resource.task_definition.desired_state).RequiresCompatibilities == ["MANAGED_INSTANCES"] && jsondecode(aws_cloudcontrolapi_resource.task_definition.desired_state).TrustedExecutionConfiguration.IsolationMode == "ISOLATED_SANDBOX"
    error_message = "The task definition must use Managed Instances and isolated sandbox trusted execution."
  }

  assert {
    condition     = aws_ecs_service.this.task_definition == aws_cloudcontrolapi_resource.task_definition.id && contains([for strategy in aws_ecs_service.this.capacity_provider_strategy : strategy.capacity_provider], aws_cloudcontrolapi_resource.capacity_provider.id)
    error_message = "The ECS service must use the Nitro task definition and capacity provider."
  }
}

run "confidential_mode_requires_attestation_policy" {
  command = plan

  variables {
    cluster_name       = "nitro-test"
    vpc_id             = "vpc-12345678"
    private_subnet_ids = ["subnet-12345678"]
    isolation_mode     = "CONFIDENTIAL_SANDBOX"
  }

  expect_failures = [
    aws_cloudcontrolapi_resource.task_definition
  ]
}

run "confidential_mode_configures_attestation" {
  command = apply

  variables {
    cluster_name       = "nitro-test"
    vpc_id             = "vpc-12345678"
    private_subnet_ids = ["subnet-12345678"]
    isolation_mode     = "CONFIDENTIAL_SANDBOX"
    attestation_policy = "dGVzdC1hdHRlc3RhdGlvbi1wb2xpY3k="
  }

  assert {
    condition     = jsondecode(aws_cloudcontrolapi_resource.task_definition.desired_state).TrustedExecutionConfiguration.AttestationPolicy == "dGVzdC1hdHRlc3RhdGlvbi1wb2xpY3k="
    error_message = "Confidential task definitions must pass the attestation policy envelope."
  }
}

run "existing_cluster_skips_cluster_creation" {
  command = apply

  variables {
    create_cluster     = false
    create_log_group   = false
    cluster_name       = "existing-ecs"
    vpc_id             = "vpc-12345678"
    private_subnet_ids = ["subnet-12345678"]
  }

  assert {
    condition     = length(aws_ecs_cluster.this) == 0 && length(data.aws_ecs_cluster.existing) == 1 && length(aws_cloudwatch_log_group.this) == 0
    error_message = "Setting create_cluster = false and create_log_group = false must reuse an existing ECS cluster and log group."
  }

  assert {
    condition     = aws_ecs_service.this.cluster == data.aws_ecs_cluster.existing[0].id && jsondecode(aws_cloudcontrolapi_resource.capacity_provider.desired_state).ClusterName == "existing-ecs" && output.cloudwatch_log_group_name == "/aws/ecs/existing-ecs"
    error_message = "The capacity provider, service, and log configuration must attach to the existing ECS cluster."
  }
}

run "custom_image_respects_container_command" {
  command = apply

  variables {
    cluster_name       = "custom-cmd-test"
    vpc_id             = "vpc-12345678"
    private_subnet_ids = ["subnet-12345678"]
    container_image    = "public.ecr.aws/nginx/nginx-unprivileged:alpine"
  }

  assert {
    condition     = !contains(keys(jsondecode(aws_cloudcontrolapi_resource.task_definition.desired_state).ContainerDefinitions[0]), "Command")
    error_message = "Custom container images must not have their default CMD overridden when container_command is unset."
  }
}
