include "root" { path = find_in_parent_folders() }

terraform {
  source = "../../../infra-modules/iam-role-from-json"
}

inputs = {
  role_name               = "gha-platform-bump-ecr-readonly"
  assume_role_policy_json = file("../../../iam/policies/gha-platform-bump-ecr-readonly-trust.json")
  inline_policy_json      = file("../../../iam/policies/gha-ecr-push.json")
  tags = { Env = "shared", ManagedBy = "terragrunt" }
}

# Optional provider pinning (keeps it consistent)
generate "provider_override" {
  path      = "zz_provider_override.tf"
  if_exists = "overwrite"
  contents  = <<EOF
terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.69" }
  }
}
provider "aws" { region = "us-east-1" }
EOF
}
