# app

Small demo application containerized by `Dockerfile` and published by the root GitHub Actions release workflow.

## Public Template Configuration

The workflow intentionally avoids hard-coded account IDs, ARNs, repository names, and role names. Configure these as GitHub repository variables:

* `AWS_REGION`: AWS region, for example `us-east-1`.
* `APP_ECR_REPOSITORY`: ECR repository name for the application image.
* `PLATFORM_VALUES_FILE`: platform values file to update after pushing an image.
* `AWS_ROLE_TO_ASSUME`: full IAM role ARN used by GitHub Actions OIDC.

Use `.env.example` as a local checklist only. Do not commit filled-in `.env` files, private keys, tokens, AWS credentials, or generated artifacts.
