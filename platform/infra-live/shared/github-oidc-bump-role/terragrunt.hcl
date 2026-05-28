include "root" { path = find_in_parent_folders() }

terraform {
  source = "../../../infra-modules/iam-role-from-json"
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  env        = local.env_config.locals
}

inputs = {
  role_name               = local.env.gha_ecr_role_name
  assume_role_policy_json = file("../../../iam/policies/gha-platform-bump-ecr-readonly-trust.json")
  inline_policy_json      = file("../../../iam/policies/gha-ecr-push.json")
  tags                    = local.env.tags
}
