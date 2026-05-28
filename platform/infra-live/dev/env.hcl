locals {
  env          = "dev"
  cluster_name = "__DEV_CLUSTER_NAME__"

  vpc_cidr       = "10.0.0.0/16"
  azs            = ["us-east-1a", "us-east-1b"]
  public_subnets = ["10.0.10.0/24", "10.0.20.0/24"]

  cluster_version = "1.29"
  node_group_name = "spot-ng"
  capacity_type   = "SPOT"
  instance_types  = ["t3.small"]
  desired_size    = 1
  min_size        = 1
  max_size        = 2

  external_secrets_role_name = "__DEV_EXTERNAL_SECRETS_ROLE_NAME__"
  app_secret_path            = "__DEV_APP_SECRET_PATH__"

  tags = {
    Project = "__PROJECT_NAME__"
    Env     = "dev"
  }
}
