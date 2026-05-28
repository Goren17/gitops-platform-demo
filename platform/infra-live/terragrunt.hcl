remote_state {
  backend = "s3"
  config = {
    bucket         = "__TF_STATE_BUCKET__"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "__TF_LOCK_TABLE__"
    key            = "${path_relative_to_include()}/terraform.tfstate"
  }
}

generate "backend" {
  path      = "backend.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
terraform {
  backend "s3" {}
}
EOF
}

locals { common_tags = { Project = "__PROJECT_NAME__" } }
inputs  = { tags = local.common_tags }
