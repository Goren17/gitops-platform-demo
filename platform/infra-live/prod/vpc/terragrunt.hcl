include "root" { path = find_in_parent_folders() }

terraform {
  source = "tfr:///terraform-aws-modules/vpc/aws?version=5.8.1"
}

inputs = {
  name                               = "__PROD_CLUSTER_NAME__"
  cidr                               = "10.1.0.0/16"
  azs                                = ["us-east-1a", "us-east-1b"]
  public_subnets                     = ["10.1.10.0/24", "10.1.20.0/24"]
  enable_nat_gateway                 = false
  single_nat_gateway                 = false
  enable_dns_hostnames               = true
  enable_dns_support                 = true
  public_subnet_tags                 = { "kubernetes.io/role/elb" = "1" }
  tags                               = { Env = "prod" }
  map_public_ip_on_launch            = true
  public_subnet_map_public_ip_on_launch = true
}

# Match dev’s provider pin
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
