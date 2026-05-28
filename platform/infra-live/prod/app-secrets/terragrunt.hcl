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

  # keep these mocks only if you want to run plan without having applied eks yet
  mock_outputs = {
    oidc_provider_arn       = "arn:aws:iam::__AWS_ACCOUNT_ID__:oidc-provider/oidc.eks.us-east-1.amazonaws.com/id/${local.env.eks_oidc_id}"
    cluster_oidc_issuer_url = "https://oidc.eks.us-east-1.amazonaws.com/id/${local.env.eks_oidc_id}"
  }
  mock_outputs_allowed_terraform_commands = ["init", "plan", "apply", "destroy", "terragrunt-info"]
}

inputs = {
  role_name                 = local.env.external_secrets_role_name
  namespace                 = "external-secrets"
  service_account_name      = "external-secrets"
  service_account_namespace = "external-secrets"

  # 🔧 use the actual outputs you just listed
  oidc_provider_arn = dependency.eks.outputs.oidc_provider_arn
  oidc_provider_url = dependency.eks.outputs.cluster_oidc_issuer_url

  # your IRSA module expects a single inline policy json (not policy_statements)
  inline_policy_json = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid    = "SecretsManagerReadProdDemoAppConfig",
        Effect = "Allow",
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret",
          "secretsmanager:ListSecrets"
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
