remote_state {
  backend = "s3"
  config = {
    bucket         = "__TF_STATE_BUCKET__"
    region         = local.aws_region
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

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.69"
    }
  }
}

provider "aws" {
  region = "${local.aws_region}"
}
EOF
}

locals {
  aws_region  = "us-east-1"
  common_tags = { Project = "__PROJECT_NAME__" }
}

inputs = {
  tags = local.common_tags
}
