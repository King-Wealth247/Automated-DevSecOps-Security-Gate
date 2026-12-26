# infra/aws/ — optional AWS OIDC / EC2 path

The core gate does not require AWS. This directory holds the optional AWS OIDC trust policy and EC2 bootstrap template for teams that want to deploy the published GHCR image to an AWS VM.

## Setup (separate / optional)

1. Configure the GitHub OIDC trust in AWS IAM for repo `<owner>/<repo>` and the role intended for GitHub Actions.
2. Create/use the required GitHub Secrets: `AWS_ROLE_ARN`, `AWS_REGION`, `AWS_ACCOUNT_ID` (see `oidc-github-actions.yaml` and `README.md` for the exact variables used).
3. Test identity with `.github/workflows/aws-oidc-test.yml` (manual `workflow_dispatch`).
4. Provision EC2 from `oidc-github-actions.yaml` only after the OIDC role is verified.

Note: a new AWS account may block resource creation until AWS-side verification completes; if so, the core gate (build/scan/decide/publish) still works without AWS.

See root [SETUP.md](../../SETUP.md).
