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
