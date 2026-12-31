data "aws_partition" "current" {}
data "aws_region" "current" {}

resource "aws_ecs_cluster" "this" {
  count = var.create_cluster ? 1 : 0
  name  = var.cluster_name

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = merge(var.tags, { Environment = var.environment })
}

data "aws_ecs_cluster" "existing" {
  count        = var.create_cluster ? 0 : 1
  cluster_name = var.cluster_name
}

locals {
  cluster_id     = var.create_cluster ? aws_ecs_cluster.this[0].id : data.aws_ecs_cluster.existing[0].id
  cluster_name   = var.create_cluster ? aws_ecs_cluster.this[0].name : data.aws_ecs_cluster.existing[0].cluster_name
  log_group_name = var.create_log_group ? aws_cloudwatch_log_group.this[0].name : "/aws/ecs/${var.cluster_name}"
  effective_container_command = (
    var.container_command != null
    ? var.container_command
    : (var.container_image == "public.ecr.aws/docker/library/busybox:1.36.1" ? ["/bin/sh", "-c", "while true; do sleep 3600; done"] : null)
  )
}

resource "aws_cloudwatch_log_group" "this" {
  count             = var.create_log_group ? 1 : 0
  name              = "/aws/ecs/${var.cluster_name}"
  retention_in_days = var.log_retention_days
  tags              = merge(var.tags, { Environment = var.environment })
}

resource "aws_security_group" "tasks" {
  name_prefix = "${var.cluster_name}-tasks-"
  description = "ECS Nitro Sandbox task ENIs; no inbound traffic by default"
  vpc_id      = var.vpc_id

  egress {
    description = "HTTPS to image registries and AWS APIs; route through NAT or VPC endpoints"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Environment = var.environment })
}

resource "aws_iam_role" "execution" {
  name_prefix = "${var.cluster_name}-exec-"
  description = "ECS task execution role for image pulls and logs"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role" "task" {
  name_prefix = "${var.cluster_name}-task-"
  description = "IAM role assumed by the sandboxed task"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = var.tags
}

# ECS requires this instance-role name prefix for its Managed Instances policy.
resource "aws_iam_role" "instance" {
  name_prefix = "ecsInstanceRole-"
  description = "Instance profile role for ECS Managed Instances"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "instance" {
  role       = aws_iam_role.instance.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonECSInstanceRolePolicyForManagedInstances"
}

resource "aws_iam_instance_profile" "instance" {
  name_prefix = "ecsInstanceProfile-"
  role        = aws_iam_role.instance.name
  tags        = var.tags
}

resource "aws_iam_role" "infrastructure" {
  name_prefix = "${var.cluster_name}-infra-"
  description = "Infrastructure role for ECS Managed Instances"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "infrastructure" {
  role       = aws_iam_role.infrastructure.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonECSInfrastructureRolePolicyForManagedInstances"
}

resource "aws_iam_role_policy" "infrastructure_pass_instance_role" {
  name = "pass-managed-instance-role"
  role = aws_iam_role.infrastructure.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "iam:PassRole"
      Resource = aws_iam_role.instance.arn
      Condition = {
        StringLike = { "iam:PassedToService" = "ec2.amazonaws.com" }
      }
    }]
  })
}

# Cloud Control exposes the ECS API fields that the native AWS provider does not yet model.
resource "aws_cloudcontrolapi_resource" "capacity_provider" {
  type_name = "AWS::ECS::CapacityProvider"

  desired_state = jsonencode({
    Name        = "${var.cluster_name}-nitro"
    ClusterName = local.cluster_name
    Tags        = [for key, value in merge(var.tags, { Environment = var.environment }) : { Key = key, Value = value }]
    ManagedInstancesProvider = {
      InfrastructureRoleArn = aws_iam_role.infrastructure.arn
      PropagateTags         = "CAPACITY_PROVIDER"
      InstanceLaunchTemplate = {
        Ec2InstanceProfileArn = aws_iam_instance_profile.instance.arn
        NitroEnclavesEnabled  = true
        CapacityOptionType    = "ON_DEMAND"
        NetworkConfiguration = {
          Subnets        = var.private_subnet_ids
          SecurityGroups = [aws_security_group.tasks.id]
        }
        InstanceRequirements = {
          VCpuCount            = { Min = 4, Max = 8 }
          MemoryMiB            = { Min = 8192, Max = 32768 }
          InstanceGenerations  = ["current"]
          BurstablePerformance = "excluded"
          BareMetal            = "excluded"
        }
      }
    }
  })

  depends_on = [
    aws_iam_role_policy_attachment.instance,
    aws_iam_role_policy_attachment.infrastructure,
    aws_iam_role_policy.infrastructure_pass_instance_role
  ]
}

resource "aws_cloudcontrolapi_resource" "task_definition" {
  type_name = "AWS::ECS::TaskDefinition"

  desired_state = jsonencode({
    Family                  = "${var.cluster_name}-sandbox"
    RequiresCompatibilities = ["MANAGED_INSTANCES"]
    NetworkMode             = "awsvpc"
    Cpu                     = var.task_cpu
    Memory                  = var.task_memory
    ExecutionRoleArn        = aws_iam_role.execution.arn
    TaskRoleArn             = aws_iam_role.task.arn
    RuntimePlatform = {
      OperatingSystemFamily = "LINUX"
      CpuArchitecture       = "X86_64"
    }
    TrustedExecutionConfiguration = merge(
      { IsolationMode = var.isolation_mode },
      var.attestation_policy == null ? {} : { AttestationPolicy = var.attestation_policy }
    )
    ContainerDefinitions = [merge(
      {
        Name                   = "sandbox-app"
        Image                  = var.container_image
        Essential              = true
        User                   = "10001"
        ReadonlyRootFilesystem = true
        LogConfiguration = {
          LogDriver = "awslogs"
          Options = {
            "awslogs-group"         = local.log_group_name
            "awslogs-region"        = data.aws_region.current.region
            "awslogs-stream-prefix" = "sandbox"
          }
        }
        LinuxParameters = {
          InitProcessEnabled = true
          Capabilities       = { Drop = ["ALL"] }
        }
      },
      local.effective_container_command == null ? {} : { Command = local.effective_container_command }
    )]
    Tags = [for key, value in merge(var.tags, { Environment = var.environment }) : { Key = key, Value = value }]
  })

  depends_on = [aws_iam_role_policy_attachment.execution]

  lifecycle {
    precondition {
      condition     = var.isolation_mode != "CONFIDENTIAL_SANDBOX" || var.attestation_policy != null
      error_message = "attestation_policy must be set when isolation_mode is CONFIDENTIAL_SANDBOX."
    }
  }
}

resource "aws_ecs_service" "this" {
  name            = "${var.cluster_name}-service"
  cluster         = local.cluster_id
  task_definition = aws_cloudcontrolapi_resource.task_definition.id
  desired_count   = var.desired_count
  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [aws_security_group.tasks.id]
    assign_public_ip = false
  }
  capacity_provider_strategy {
    capacity_provider = aws_cloudcontrolapi_resource.capacity_provider.id
    weight            = 1
  }
  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  wait_for_steady_state              = var.wait_for_steady_state
  tags                               = merge(var.tags, { Environment = var.environment })

  depends_on = [
    aws_iam_role_policy_attachment.execution,
    aws_cloudcontrolapi_resource.capacity_provider
  ]
}
