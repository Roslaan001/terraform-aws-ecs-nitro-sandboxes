mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_ecs_cluster" {
    defaults = {
      id           = "arn:aws:ecs:us-east-1:123456789012:cluster/existing-ecs"
      arn          = "arn:aws:ecs:us-east-1:123456789012:cluster/existing-ecs"
      cluster_name = "existing-ecs"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/mock", name = "mock" }
  }
  mock_resource "aws_security_group" {
    defaults = { id = "sg-0123456789abcdef0" }
  }
  mock_resource "aws_iam_instance_profile" {
    defaults = { arn = "arn:aws:iam::123456789012:instance-profile/mock", name = "mock" }
  }
  mock_resource "aws_cloudcontrolapi_resource" {
    defaults = { id = "nitro-test-nitro", properties = "{}" }
  }
}

run "creates_ecs_nitro_platform" {
  command = apply

  variables {
    cluster_name       = "nitro-test"
    vpc_id             = "vpc-12345678"
    private_subnet_ids = ["subnet-12345678"]
  }

  assert {
    condition     = aws_ecs_cluster.this[0].name == "nitro-test"
    error_message = "The platform module must create the requested ECS cluster by default."
  }

  assert {
    condition     = jsondecode(aws_cloudcontrolapi_resource.capacity_provider.desired_state).ManagedInstancesProvider.InstanceLaunchTemplate.NitroEnclavesEnabled == true
    error_message = "The capacity provider must enable Nitro Sandbox support."
  }
}

run "attaches_platform_to_existing_cluster" {
  command = apply

  variables {
    create_cluster     = false
    cluster_name       = "existing-ecs"
    vpc_id             = "vpc-12345678"
    private_subnet_ids = ["subnet-12345678"]
  }

  assert {
    condition     = length(aws_ecs_cluster.this) == 0 && length(data.aws_ecs_cluster.existing) == 1
    error_message = "create_cluster=false must use the named existing cluster."
  }

  assert {
    condition     = jsondecode(aws_cloudcontrolapi_resource.capacity_provider.desired_state).ClusterName == "existing-ecs"
    error_message = "The Nitro capacity provider must be configured for the existing cluster."
  }
}
