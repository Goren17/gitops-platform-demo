include "root" { path = find_in_parent_folders() }

terraform {
  source = "tfr:///terraform-aws-modules/vpc/aws?version=5.8.1"
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  env        = local.env_config.locals
}

inputs = {
  name                                  = local.env.cluster_name
  cidr                                  = local.env.vpc_cidr
  azs                                   = local.env.azs
  public_subnets                        = local.env.public_subnets
  enable_nat_gateway                    = false
  single_nat_gateway                    = false
  enable_dns_hostnames                  = true
  enable_dns_support                    = true
  public_subnet_tags                    = { "kubernetes.io/role/elb" = "1" }
  tags                                  = local.env.tags
  map_public_ip_on_launch               = true
  public_subnet_map_public_ip_on_launch = true
}
