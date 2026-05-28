include "root" { path = find_in_parent_folders() }

terraform {
  source = "../../../infra-modules/github-oidc-provider"
}

generate "provider_override" {
  path      = "zz_provider_override.tf"
  if_exists = "overwrite"
  contents  = <<EOF
terraform {
  required_providers { aws = { source = "hashicorp/aws", version = "~> 5.69" } }
}
provider "aws" { region = "us-east-1" }
EOF
}
