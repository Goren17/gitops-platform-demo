# infra-live/prod/eks/terragrunt.hcl
include "root" { path = find_in_parent_folders() }

terraform {
  source = "tfr:///terraform-aws-modules/eks/aws?version=20.0.0"
}

dependency "vpc" {
  config_path = "../vpc"
}

inputs = {
  cluster_name    = "__PROD_CLUSTER_NAME__"
  cluster_version = "1.29"

  enable_irsa = true

  node_security_group_additional_rules = {
    node_to_node_all = {
      description = "Allow all traffic between worker nodes (east-west)"
      protocol    = "-1"
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      self        = true
    }
  }

  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = false

  vpc_id     = dependency.vpc.outputs.vpc_id
  subnet_ids = dependency.vpc.outputs.public_subnets

  cluster_addons = {
    coredns    = { most_recent = true }
    kube-proxy = { most_recent = true }
    vpc-cni    = { most_recent = true }
  }

  enable_cluster_creator_admin_permissions = true

  eks_managed_node_groups = {
    on_demand_ng = {
      ami_type       = "AL2_x86_64"
      capacity_type  = "ON_DEMAND"
      instance_types = ["t3.medium"]         # was t3.small; bumping gives more pod IPs
      desired_size   = 2                      # <- fix: add capacity
      min_size       = 1
      max_size       = 4
      subnet_ids     = dependency.vpc.outputs.public_subnets
      create_launch_template = true
      launch_template_network_interfaces = [
        { associate_public_ip_address = true }
      ]

      iam_role_additional_policies = {
        ecr_readonly = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
      }
    }
  }

  tags = { Env = "prod" }
}

generate "provider_override" {
  path      = "zz_provider_override.tf"
  if_exists = "overwrite"
  contents  = <<EOF
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.69"
    }
  }
}
provider "aws" { region = "us-east-1" }
EOF
}
