include "root" { path = find_in_parent_folders() }

terraform {
  source = "tfr:///terraform-aws-modules/ecr/aws?version=2.2.0"
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  env        = local.env_config.locals
}

inputs = {
  repository_name                         = local.env.ecr_repository_name
  repository_image_tag_mutability         = "MUTABLE"
  repository_image_scanning_configuration = { scan_on_push = true }
  repository_encryption_type              = "AES256"
  repository_force_delete                 = false
  repository_lifecycle_policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Expire untagged after 30d"
      selection = {
        tagStatus   = "untagged"
        countType   = "sinceImagePushed"
        countUnit   = "days"
        countNumber = 30
      }
      action = { type = "expire" }
    }]
  })
  tags = local.env.tags
}
