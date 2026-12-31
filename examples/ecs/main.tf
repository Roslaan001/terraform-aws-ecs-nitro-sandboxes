terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Example   = "ecs-nitro-sandbox"
      Project   = "terraform-aws-ecs-nitro-sandboxes"
      ManagedBy = "Terraform"
    }
  }
}

variable "aws_region" {
  description = "AWS region for the example."
  type        = string
  default     = "eu-west-2"
}

variable "cluster_name" {
  description = "Unique name for the example ECS cluster."
  type        = string
  default     = "nitro-sandbox-ecs-demo"
}

variable "desired_count" {
  description = "Number of isolated tasks to run. Set to zero to create infrastructure without launching a task."
  type        = number
  default     = 1
}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, 2)
}

resource "aws_vpc" "this" {
  cidr_block           = "10.10.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = { Name = "${var.cluster_name}-vpc" }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "${var.cluster_name}-igw" }
}

resource "aws_subnet" "public" {
  for_each = { for index, az in local.azs : az => index }

  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(aws_vpc.this.cidr_block, 8, each.value)
  availability_zone       = each.key
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.cluster_name}-public-${each.key}" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }
  tags = { Name = "${var.cluster_name}-public" }
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Name = "${var.cluster_name}-nat" }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = values(aws_subnet.public)[0].id
  depends_on    = [aws_internet_gateway.this]
  tags          = { Name = "${var.cluster_name}-nat" }
}

resource "aws_subnet" "private" {
  for_each = { for index, az in local.azs : az => index }

  vpc_id            = aws_vpc.this.id
  cidr_block        = cidrsubnet(aws_vpc.this.cidr_block, 8, each.value + 10)
  availability_zone = each.key
  tags              = { Name = "${var.cluster_name}-private-${each.key}" }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }
  tags = { Name = "${var.cluster_name}-private" }
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

module "ecs_platform" {
  source = "../../"

  cluster_name       = var.cluster_name
  environment        = "dev"
  vpc_id             = aws_vpc.this.id
  private_subnet_ids = [for subnet in aws_subnet.private : subnet.id]
}

module "sandbox_workload" {
  source = "../../modules/workload"

  workload_name          = "sample"
  cluster_name           = module.ecs_platform.cluster_name
  capacity_provider_name = module.ecs_platform.capacity_provider_name
  vpc_id                 = aws_vpc.this.id
  private_subnet_ids     = [for subnet in aws_subnet.private : subnet.id]
  isolation_mode         = "ISOLATED_SANDBOX"
  desired_count          = var.desired_count
  container_image        = "public.ecr.aws/docker/library/busybox:1.36.1"
}

output "ecs_cluster_name" {
  value = module.ecs_platform.cluster_name
}

output "capacity_provider_name" {
  value = module.ecs_platform.capacity_provider_name
}

output "task_definition_arn" {
  value = module.sandbox_workload.task_definition_arn
}

output "service_name" {
  value = module.sandbox_workload.service_name
}
