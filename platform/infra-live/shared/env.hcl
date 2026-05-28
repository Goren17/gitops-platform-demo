locals {
  env                 = "shared"
  ecr_repository_name = "__APP_ECR_REPOSITORY__"
  gha_ecr_role_name   = "gha-platform-bump-ecr-readonly"

  tags = {
    Project   = "__PROJECT_NAME__"
    Env       = "shared"
    ManagedBy = "terragrunt"
  }
}
