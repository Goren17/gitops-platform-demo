# infra-live/dev/app-secrets/terragrunt.hcl
include "root" { path = find_in_parent_folders() }

terraform {
  source = "../../../infra-modules/irsa-role"
}

locals {
  env_config = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  env        = local.env_config.locals
}

dependency "eks" {
  config_path = "../eks"

  # these can be anything syntactically valid, they’re only used to satisfy interpolation during destroy
  mock_outputs = {
    oidc_provider_arn       = "arn:aws:iam::__AWS_ACCOUNT_ID__:oidc-provider/dummy"
    cluster_oidc_issuer_url = "https://oidc.eks.us-east-1.amazonaws.com/id/DUMMY"
    cluster_name            = "dummy"
  }

  # IMPORTANT: include "destroy" so Terragrunt will use the mocks while destroying
  mock_outputs_allowed_terraform_commands = ["init", "plan", "apply", "destroy", "terragrunt-info"]

  # (optional alternative) you can also skip reading real outputs entirely:
  # skip_outputs = true
}
inputs = {
  role_name                 = local.env.external_secrets_role_name
  namespace                 = "external-secrets"
  service_account_name      = "external-secrets"
  service_account_namespace = "external-secrets"

  # Use real EKS outputs
  oidc_provider_arn = dependency.eks.outputs.oidc_provider_arn
  oidc_provider_url = dependency.eks.outputs.cluster_oidc_issuer_url

  # IMPORTANT: Secrets Manager ARNs have a random suffix -> use a wildcard "*"
  inline_policy_json = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid    = "SMReadDemoAppConfig",
        Effect = "Allow",
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ],
        Resource = "arn:aws:secretsmanager:us-east-1:__AWS_ACCOUNT_ID__:secret:${local.env.app_secret_path}*"
      },
      {
        Sid      = "SMList",
        Effect   = "Allow",
        Action   = "secretsmanager:ListSecrets",
        Resource = "*"
      }
    ]
  })

  managed_policy_arns = []
  tags                = local.env.tags
}
