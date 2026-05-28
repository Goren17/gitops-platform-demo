include "root" { path = find_in_parent_folders() }

terraform {
  source = "../../../infra-modules/irsa-role"
}

dependency "eks" {
  config_path = "../eks"

  # keep these mocks only if you want to run plan without having applied eks yet
  mock_outputs = {
    oidc_provider_arn       = "arn:aws:iam::__AWS_ACCOUNT_ID__:oidc-provider/oidc.eks.us-east-1.amazonaws.com/id/__PROD_EKS_OIDC_ID__"
    cluster_oidc_issuer_url = "https://oidc.eks.us-east-1.amazonaws.com/id/__PROD_EKS_OIDC_ID__"
  }
  mock_outputs_allowed_terraform_commands = ["init","plan","apply"]
}

inputs = {
  role_name                 = "__PROD_EXTERNAL_SECRETS_ROLE_NAME__"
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
      Resource = "arn:aws:secretsmanager:us-east-1:__AWS_ACCOUNT_ID__:secret:__PROD_APP_SECRET_PATH__*"
    },
    {
      Sid    = "SMList",
      Effect = "Allow",
      Action = "secretsmanager:ListSecrets",
      Resource = "*"
    }
    ]
})

  managed_policy_arns = []
  tags = { Env = "prod" }
}

generate "provider_override" {
  path      = "zz_provider_override.tf"
  if_exists = "overwrite"
  contents  = <<EOF
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.69"
    }
  }
}
provider "aws" { region = "us-east-1" }
EOF
}
