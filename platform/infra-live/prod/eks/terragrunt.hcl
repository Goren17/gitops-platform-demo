# infra-live/prod/eks/terragrunt.hcl
include "root" { path = find_in_parent_folders() }

terraform {
  source = "tfr:///terraform-aws-modules/eks/aws?version=20.0.0"
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  env        = local.env_config.locals
}

dependency "vpc" {
  config_path = "../vpc"

  mock_outputs = {
    vpc_id         = "vpc-000000"
    public_subnets = []
  }

  mock_outputs_allowed_terraform_commands = ["destroy", "state", "plan", "terragrunt-info"]
}

inputs = {
  cluster_name    = local.env.cluster_name
  cluster_version = local.env.cluster_version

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
    (local.env.node_group_name) = {
      ami_type               = "AL2_x86_64"
      capacity_type          = local.env.capacity_type
      instance_types         = local.env.instance_types
      desired_size           = local.env.desired_size
      min_size               = local.env.min_size
      max_size               = local.env.max_size
      subnet_ids             = dependency.vpc.outputs.public_subnets
      create_launch_template = true
      launch_template_network_interfaces = [
        { associate_public_ip_address = true }
      ]

      iam_role_additional_policies = {
        ecr_readonly = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
      }
    }
  }

  tags = local.env.tags
}
