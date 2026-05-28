# gitops-platform-demo

Portfolio-friendly monorepo showing a small application and the infrastructure/GitOps configuration used to build, publish, and deploy it.

## Layout

```text
app/        # demo application and Dockerfile
platform/   # Terragrunt/Terraform, IAM policy templates, Helm chart, Argo CD apps
.github/    # opt-in example workflow for image build and GitOps values bump
```

## What This Demonstrates

* Container build and ECR push from GitHub Actions using AWS OIDC.
* GitOps-style deployment configuration with Argo CD app manifests.
* Kubernetes app packaging with a reusable Helm chart.
* EKS, IRSA, External Secrets, ECR, VPC, and IAM configuration as code.
* Public-safe template placeholders instead of real account IDs, ARNs, role names, repo names, and secret paths.

## Configuration

The repo is sanitized for public use. Replace placeholder values before deploying:

* `__AWS_ACCOUNT_ID__`
* `__GITHUB_ORG__`
* `__PROJECT_NAME__`
* `__TF_STATE_BUCKET__`
* `__TF_LOCK_TABLE__`
* `__DEV_CLUSTER_NAME__`, `__PROD_CLUSTER_NAME__`
* `__DEV_EKS_OIDC_ID__`, `__PROD_EKS_OIDC_ID__`
* `__DEV_EXTERNAL_SECRETS_ROLE_NAME__`, `__PROD_EXTERNAL_SECRETS_ROLE_NAME__`
* `__APP_ECR_REPOSITORY__`, `__ECR_REPOSITORY__`
* `__APP_SECRET_NAME__`, `__APP_SERVICE_NAME__`
* `__DEV_APP_SECRET_PATH__`, `__PROD_APP_SECRET_PATH__`

Use `platform/.env.example` and `app/.env.example` as checklists. Do not commit filled `.env` files, Terraform state, kubeconfigs, private keys, tokens, or raw Kubernetes `Secret` manifests.

## GitHub Actions Example

The workflow under `.github/workflows/example-build-and-bump.yml` is intentionally manual-only and disabled by default. This keeps the public template from failing on normal pushes while still showing the intended delivery path.

To run it against real infrastructure, set repository variable `ENABLE_REAL_DEPLOY=true`, then configure:

* `AWS_REGION`
* `APP_ECR_REPOSITORY`
* `AWS_ROLE_TO_ASSUME`
* `PLATFORM_VALUES_FILE`, defaults to `platform/k8s/envs/dev/values/demo.yaml`

Run it manually from the GitHub Actions UI. The workflow builds `app/`, pushes the image, then opens or updates a branch with the new image tag in the platform values file.
