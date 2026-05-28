#################################################
# GitOps Platform — Bootstrap, Deploy & Operate
#################################################

## Overview

This repo provisions and operates a GitOps-enabled Kubernetes platform for dev, staging, and prod:

* Infra: EKS clusters per env via Terragrunt/Terraform.
* GitOps: Argo CD with app-of-apps (root) pattern.
* Ingress: ingress-nginx fronted by AWS ALB.
* Secrets: external-secrets pulling from AWS Secrets Manager/SSM.
* Apps: one chart (k8s/charts/app) reused across envs.
* CI/CD: the root workflow builds the app image, pushes it to ECR, then bumps values in this repo; Argo CD auto-syncs.

## Repos & Layout

infra-live/                 # terragrunt “live” stack
  terragrunt.hcl            # remote state, provider, shared defaults
  dev/                      # per-env infra (EKS, IRSA, etc.)
    env.hcl                 # dev names, CIDRs, node sizing, secret paths
  prod/
    env.hcl                 # prod names, CIDRs, node sizing, secret paths
  shared/                   # shared bits (ECR, GitHub OIDC, roles)
    env.hcl                 # account-wide/shared names and tags
infra-modules/              # thin TF modules we reuse
k8s/
  charts/app/               # reusable Helm chart (svc/deploy/ingress, probes)
    values.yaml             # shared defaults (imagePullPolicy, ports, probes…)
  envs/
    dev/
      apps/                 # Argo Applications for the env
        root.yaml           # app-of-apps (creates demo + raw-manifests + ingress)
        demo.yaml           # app instance (uses shared chart)
        external-secrets.yaml / ingress-nginx.yaml
        raw/                # raw objects (ClusterSecretStore, ExternalSecret…)
          clustersecretstore.yaml
          dev-externalsecret.yaml
          raw.yaml          # (Argo app for the raw folder)
      values/demo.yaml      # env-specific values (image tag, host, env vars)
    staging/…               # same shape as dev (has root/demo; add raw if needed)
    prod/…                  # prod root/demo/raw
.github/workflows/          # optional workflows for platform repo (if any)
DOCS.md 

## Prereqs

* AWS account, CLI, and admin creds for bootstrap.
* Terraform & Terragrunt installed.
* GitHub repo variables configured for the workflow if you enable image publishing.
* S3/DynamoDB remote state (already configured in terragrunt root).
* A public GitHub OIDC provider or reuse the one we create.

## Public Template Placeholders

This repo intentionally uses placeholders instead of account-specific IDs, ARNs, repo names, cluster names, and secret paths. Copy `.env.example` as your deployment checklist, then replace the matching placeholders in the tracked manifests before applying Terraform or syncing Argo CD.

Common placeholders:

* `__AWS_ACCOUNT_ID__`: your 12-digit AWS account ID.
* `__AWS_REGION__`: AWS region if you choose to parameterize region-specific files.
* `__PROJECT_NAME__`: project tag value.
* `__GITHUB_ORG__`, `__PLATFORM_REPO_NAME__`, `__APP_REPO_NAME__`: GitHub org and repo names used by Argo CD and GitHub OIDC trust policies.
* `__TF_STATE_BUCKET__`, `__TF_LOCK_TABLE__`: remote Terraform state S3 bucket and DynamoDB lock table.
* `__DEV_CLUSTER_NAME__`, `__PROD_CLUSTER_NAME__`: EKS/VPC names.
* `__DEV_EKS_OIDC_ID__`, `__PROD_EKS_OIDC_ID__`: EKS OIDC issuer IDs from the cluster outputs.
* `__DEV_EXTERNAL_SECRETS_ROLE_NAME__`, `__PROD_EXTERNAL_SECRETS_ROLE_NAME__`: IRSA role names for external-secrets.
* `__ECR_REPOSITORY__`, `__APP_ECR_REPOSITORY__`: ECR repository names.
* `__APP_SECRET_NAME__`: Kubernetes Secret and ExternalSecret target name.
* `__APP_SERVICE_NAME__`: Kubernetes Service name used in quick checks.
* `__DEV_APP_SECRET_PATH__`, `__PROD_APP_SECRET_PATH__`: AWS Secrets Manager paths consumed by ExternalSecret.

Do not commit filled-in `.env` files, Terraform state, kubeconfigs, private keys, or raw Kubernetes `Secret` manifests. Local Terragrunt/Terraform caches are ignored and should not be pushed.

## Bootstrap (one-time)

Do these once per account. Commands run from the platform repo root unless noted.

### Shared Infra

* ECR (shared)

cd infra-live/shared/ecr
terragrunt init
terragrunt apply -auto-approve

This creates __AWS_ACCOUNT_ID__.dkr.ecr.us-east-1.amazonaws.com/<repo> (e.g. __ECR_REPOSITORY__).

* GitHub OIDC provider (if you don’t already have one in the account)

cd ../github-oidc-provider
terragrunt init
terragrunt apply -auto-approve

If it already exists, Terraform will warn with EntityAlreadyExists—that’s fine.

* GitHub Actions roles

Push to ECR: gha-platform-bump-ecr (write)
(Optional) Read-only role: gha-platform-bump-ecr-readonly
(Optional) platform-bump role (if you want GH to commit to platform via HTTPS PAT; we used SSH key path)

cd ../github-oidc-bump-role
terragrunt init
terragrunt apply -auto-approve

Trust policy allows your GH org/repos via OIDC and restricts to the intended workflow.

### Per-Environment Infra

For dev, then repeat for staging and prod:
cd infra-live/dev/eks
terragrunt init
terragrunt apply -auto-approve

This outputs the EKS OIDC issuer, used by IRSA roles (e.g. for external-secrets).

### Argo CD Bootstrap

Install Argo CD (either via helm or the upstream install manifest). Commonly:

kubectl create ns argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

Expose Argo (ingress, LoadBalancer svc, or port-forward):
kubectl -n argocd port-forward svc/argocd-server 8080:443
# https://localhost:8080


Login with CLI (you already did this earlier):
argocd login <ARGO_URL> --username admin --password <initial or updated pwd> --insecure

### Bootstrap the App-of-Apps

Apply each env’s root application (this points Argo to itself to create all child apps):

### dev
kubectl apply -n argocd -f k8s/envs/dev/root.yaml

### staging
kubectl apply -n argocd -f k8s/envs/staging/root.yaml

### prod
kubectl apply -n argocd -f k8s/envs/prod/root.yaml


Argo will create:

*-raw-manifests (ClusterSecretStore & ExternalSecrets, etc.)
ingress-nginx
external-secrets
*-demo (your app)

Any other child apps you list under the root.

## Configuration Model

* Environment metadata: `infra-live/<env>/env.hcl`
Put names, CIDRs, subnet ranges, node group sizing, role names, tags, and secret paths here. Component configs under that environment read this file with `read_terragrunt_config`.

* Shared Terragrunt defaults: `infra-live/terragrunt.hcl`
Defines remote state, AWS provider generation, provider pinning, and common defaults used by every component.

* Shared defaults: k8s/charts/app/values.yaml
Put reusable defaults here (ports, resources, probes, standard env structure). You do not need to reference this file in every Argo Application — Helm uses it automatically.

* Env-specific values: k8s/envs/<env>/values/demo.yaml
Put per-env overrides (image tag, host/path, replicas, env vars referencing ExternalSecrets).

* Argo App manifests: k8s/envs/<env>/apps/*.yaml
    root.yaml: app-of-apps controller for env.
    demo.yaml: points to k8s/charts/app with helm.valueFiles: ["../../envs/<env>/values/demo.yaml"].

* Raw manifests: k8s/envs/<env>/apps/raw
    clustersecretstore.yaml (backed by IRSA + AWS access)
    *-externalsecret.yaml (maps Secrets Manager key → K8s Secret)
    raw.yaml (Argo Application for this folder)

## External Secrets (AWS Secrets Manager/SSM)

* IRSA: external-secrets controller service accounts are bound to IAM roles via OIDC. You already set this with Terragrunt (trust policy + allow secretsmanager:GetSecretValue on specific ARNs/prefixes).
* ClusterSecretStore: aws-secrets uses serviceAccountRef or IRSA IAM annotation to read AWS secrets.
* ExternalSecret: e.g. __APP_SECRET_NAME__ pulls __DEV_APP_SECRET_PATH__ (with property: APP_MESSAGE) into Secret __APP_SECRET_NAME__.
* App env: your chart consumes:
env:
  - name: APP_MESSAGE
    valueFrom:
      secretKeyRef:
        name: __APP_SECRET_NAME__
        key: APP_MESSAGE

## Ingress

* ingress-nginx runs in its own namespace (installed via *-raw-manifests or an Argo app).
* Your app ingresses target the service __APP_SERVICE_NAME__ and path /demo.
* Health (readiness/liveness) probes are configured in the chart (/healthz, /ready) and must match the container.

## Operating Guide (Day-2)
Common ArgoCD commands
# list apps
argocd app list

# get details & health
argocd app get dev-root
argocd app get dev-demo

# force sync or refresh
argocd app sync dev-demo
argocd app wait dev-demo --health

# terminate/resume operations
argocd app terminate-op dev-demo

## Kubernetes quick checks
# app image running
kubectl -n demo get deploy __APP_SERVICE_NAME__ -o jsonpath='{.spec.template.spec.containers[0].image}'; echo

# ingress LB
kubectl -n ingress-nginx get svc ingress-nginx-controller -o wide

# external-secret status
kubectl -n demo get externalsecret __APP_SECRET_NAME__ -o wide
kubectl -n demo get secret __APP_SECRET_NAME__ -o yaml

## Adding a new app

* Create k8s/envs/<env>/values/<app>.yaml (image, ingress host/path, env).
* Create k8s/envs/<env>/apps/<app>.yaml Argo Application pointing to charts/app using the values file.
* Add the <app>.yaml to the <env>/root.yaml children list (if using a directory generator, just place it under apps/).

Commit → Argo creates & syncs it.

## Troubleshooting (field-tested from my journey)

* Argo shows “failed to generate manifest … value file not found”
Use relative paths from the chart path in helm.valueFiles. Also, remember Helm automatically loads charts/app/values.yaml; only add envs/<env>/values/*.yaml here.

* 502 via ALB/Nginx

Check Service targetPort matches container port

Verify readinessProbe and livenessProbe endpoints exist and return 200.

* ExternalSecret stuck / “could not update Secret … already owned”
Only one ExternalSecret should manage a given Secret. Delete/rename the extra ES or the Secret’s ownerReferences, or set distinct target.names.

* CRDs stuck deleting / webhook loops
Scale down controllers + webhooks, remove finalizers, patch CRD conversion.strategy: None if needed, clean webhooks, then delete CRDs.

* ECR push denied
Make sure the OIDC role used by GH Actions includes:

ecr:GetAuthorizationToken
ecr:BatchCheckLayerAvailability, ecr:InitiateLayerUpload, ecr:UploadLayerPart, ecr:CompleteLayerUpload
ecr:PutImage

and the trust policy allows your workflow ref.

* “No event triggers defined in on”
Ensure your workflow starts with:

on:
  push:
    branches: [ main ]
  workflow_dispatch:

## Security Notes

* Use least privilege for IRSA and GH OIDC roles. Scope ECR and SecretsManager ARNs by repo/env prefix.
* Avoid storing long-lived tokens; prefer OIDC.
* Limit Argo CD to read-only repo deploy keys where possible.
