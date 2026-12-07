mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_data "aws_region" {
    defaults = {
      name   = "us-east-1"
      region = "us-east-1"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn  = "arn:aws:iam::123456789012:role/mock-ecs-role"
      id   = "mock-ecs-role"
      name = "mock-ecs-role"
    }
  }
}

variables {
  cluster_name       = "nitro-test"
  environment        = "test"
  vpc_id             = "vpc-0123456789abcdef0"
  private_subnet_ids = ["subnet-0123456789abcdef0"]
}

run "standard_ecs_baseline_is_plannable" {
  command = apply

  assert {
    condition     = contains([for setting in aws_ecs_cluster.this.setting : setting.name], "containerInsights")
    error_message = "The ECS cluster should enable Container Insights."
  }

  assert {
    condition     = toset(aws_ecs_task_definition.standard.requires_compatibilities) == toset(["EC2"])
    error_message = "The current baseline task definition should remain an EC2 task until Managed Instances support is wired in."
  }

  assert {
    condition     = aws_ecs_service.sample.task_definition == aws_ecs_task_definition.standard.arn
    error_message = "The current ECS service should reference the standard task definition."
  }

  assert {
    condition     = length(aws_cloudcontrolapi_resource.nitro_task_def) == 0
    error_message = "The optional Cloud Control Nitro task definition should be disabled by default."
  }
}

run "cloud_control_nitro_task_definition_is_opt_in" {
  command = apply

  variables {
    enable_cloudcontrol_nitro_task = true
    isolation_mode                 = "CONFIDENTIAL_SANDBOX"
  }

  assert {
    condition     = jsondecode(aws_cloudcontrolapi_resource.nitro_task_def[0].desired_state).TrustedExecutionConfiguration.IsolationMode == "CONFIDENTIAL_SANDBOX"
    error_message = "The Cloud Control task definition should carry the requested trusted execution isolation mode."
  }
}
