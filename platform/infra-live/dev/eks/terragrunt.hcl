# infra-live/dev/eks/terragrunt.hcl

include "root" {
  path = find_in_parent_folders()
}

terraform {
  # Pin exact module version to avoid URL encoding weirdness
  source = "tfr:///terraform-aws-modules/eks/aws?version=20.0.0"
}

dependency "vpc" {
  config_path = "../vpc"

  # we’re destroying and VPC may already be gone
  skip_outputs = true

  # satisfy any references like dependency.vpc.outputs.private_subnet_ids, etc.
  mock_outputs = {
    vpc_id                      = "vpc-000000"
    private_subnet_ids          = []
    public_subnet_ids           = []
    intra_subnet_ids            = []
    cluster_security_group_id   = ""
  }
  # only allow these mocks for destroy/state ops
  mock_outputs_allowed_terraform_commands = ["destroy", "state", "plan"]
}


inputs = {
  cluster_name    = "__DEV_CLUSTER_NAME__"
  cluster_version = "1.29"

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

  # ✅ API endpoint access (TOP LEVEL, not in cluster_addons)
  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = false

  vpc_id     = dependency.vpc.outputs.vpc_id
  subnet_ids = dependency.vpc.outputs.public_subnets

  # ✅ Only real addons here
  cluster_addons = {
    coredns    = { most_recent = true }
    kube-proxy = { most_recent = true }
    vpc-cni    = { most_recent = true }
  }

  enable_cluster_creator_admin_permissions = true

  eks_managed_node_groups = {
    spot-ng = {
      ami_type       = "AL2_x86_64"
      capacity_type  = "SPOT"
      instance_types = ["t3.small"]
      desired_size   = 1
      min_size       = 1
      max_size       = 2
      subnet_ids     = dependency.vpc.outputs.public_subnets
      create_launch_template = true
      launch_template_network_interfaces = [
        { associate_public_ip_address = true }
      ]

      iam_role_additional_policies = {
        ecr_readonly = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
      }

      # (only needed if your subnets do NOT auto-assign public IPs)
      # create_launch_template = true
      # launch_template_network_interfaces = [
      #   { associate_public_ip_address = true }
      # ]
    }
  }

  tags = { Env = "dev" }
}

# Force AWS provider v5.x (module v20 is happiest there)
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
