locals {
  env          = "prod"
  cluster_name = "__PROD_CLUSTER_NAME__"

  vpc_cidr       = "10.1.0.0/16"
  azs            = ["us-east-1a", "us-east-1b"]
  public_subnets = ["10.1.10.0/24", "10.1.20.0/24"]

  cluster_version = "1.29"
  node_group_name = "on_demand_ng"
  capacity_type   = "ON_DEMAND"
  instance_types  = ["t3.medium"]
  desired_size    = 2
  min_size        = 1
  max_size        = 4

  external_secrets_role_name = "__PROD_EXTERNAL_SECRETS_ROLE_NAME__"
  app_secret_path            = "__PROD_APP_SECRET_PATH__"
  eks_oidc_id                = "__PROD_EKS_OIDC_ID__"

  tags = {
    Project = "__PROJECT_NAME__"
    Env     = "prod"
  }
}
