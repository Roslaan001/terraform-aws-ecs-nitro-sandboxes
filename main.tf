data "aws_partition" "current" {}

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
  cluster_id   = var.create_cluster ? aws_ecs_cluster.this[0].id : data.aws_ecs_cluster.existing[0].id
  cluster_name = var.create_cluster ? aws_ecs_cluster.this[0].name : data.aws_ecs_cluster.existing[0].cluster_name
}

# ECS Managed Instances use these platform-level IAM roles and instance profile.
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

resource "aws_security_group" "managed_instances" {
  name_prefix = "${var.cluster_name}-managed-instances-"
  description = "ECS Nitro Sandbox Managed Instances; outbound HTTPS only"
  vpc_id      = var.vpc_id

  egress {
    description = "HTTPS to ECS, ECR, and AWS APIs through NAT or VPC endpoints"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Environment = var.environment })
}

# Cloud Control exposes ECS Managed Instances fields not modeled by the AWS provider.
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
          SecurityGroups = [aws_security_group.managed_instances.id]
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
