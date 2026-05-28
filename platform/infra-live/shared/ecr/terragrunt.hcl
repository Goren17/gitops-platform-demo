include "root" { path = find_in_parent_folders() }

terraform {
  source = "tfr:///terraform-aws-modules/ecr/aws?version=2.2.0"
}

inputs = {
  repository_name                         = "__APP_ECR_REPOSITORY__"
  repository_image_tag_mutability         = "MUTABLE"
  repository_image_scanning_configuration = { scan_on_push = true }
  repository_encryption_type              = "AES256"
  repository_force_delete                 = false
  repository_lifecycle_policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Expire untagged after 30d"
      selection    = {
        tagStatus   = "untagged"
        countType   = "sinceImagePushed"
        countUnit   = "days"
        countNumber = 30
      }
      action = { type = "expire" }
    }]
  })
}

# overwrite whatever the root generates here
generate "provider_slim" {
  path      = "provider.tf"
  if_exists = "overwrite"
  contents  = <<EOF
provider "aws" {
  region = "us-east-1"
}
EOF
}