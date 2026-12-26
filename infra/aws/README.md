# AWS OIDC provisioning (optional)

Optional one-time setup that lets GitHub Actions reach AWS **without any long-lived
AWS keys in the repository**. A `workflow_dispatch`-only probe workflow then
proves it live.

## What this folder deploys

| Resource | Purpose |
|---|---|
| `GitHubOIDCProvider` (`AWS::IAM::OIDCProvider`) | Trusts GitHub Actions' OIDC tokens (`token.actions.githubusercontent.com`, audience `sts.amazonaws.com`) |
| `GitHubActionsDeployRole` (`AWS::IAM::Role`) | `github-actions-devsecops-deploy` â€” assumed by Actions on PASS only, trust policy scoped to `repo:King-Wealth247/Automated-DevSecOps-Security-Gate:ref:refs/heads/main` |
| Inline policy `Pipeline3EC2Deploy` | least-privilege: describe-only EC2 (to find the test instance by tag) + `ssm:SendCommand` to **one** instance tagged `DevSecOps=pipeline3-app` (the EC2 test instance) + `aws-ssm` document/status passthrough |

Everything is free-tier-eligible (IAM/OIDC incur no cost).

## Prerequisites

- An AWS account and an IAM user/role that can run `cloudformation`,
  `iam`, `sts` (a course account or any admin profile is fine).
- AWS CLI 2.x installed.

## Step 0 â€” Install the AWS CLI (Windows)

```powershell
choco install awscli -y
# close and reopen the shell, then verify:
aws --version
```

## Step 1 â€” Configure credentials

Two ways:
- Interactive: `aws configure` (region, e.g. `us-east-1`, access key id/secret).
- Or set env vars `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` / `AWS_DEFAULT_REGION`.

> These local key pair are the ONLY long-lived credential involved, and only
> to provision the stack. The whole point of OIDC federation is that they never
> enter the repo â€” after the probe passes you can delete them. Every
> subsequent AWS call from CI is federated.
>
> Verify your identity targets the account you think it does before
> provisioning: `aws sts get-caller-identity`.

## Step 2 â€” Create the stack

From the repository root (PowerShell):

```powershell
aws cloudformation deploy `
  --template-file infra/aws/oidc-github-actions.yaml `
  --stack-name devsecops-github-oidc `
  --capabilities CAPABILITY_NAMED_IAM `
  --parameter-overrides `
    GitHubOrg=King-Wealth247 `
    GitHubRepo=Automated-DevSecOps-Security-Gate `
    AllowedRef=refs/heads/main `
    InstanceTagKey=DevSecOps `
    InstanceTagValue=pipeline3-app
```

> `CAPABILITY_NAMED_IAM` is required because the template creates a named
> IAM role/policy. If that exact provider already exists in your account
> (used by another project), redeploy with `CreateOidcProvider=false` and
> `ExistingOIDCProviderArn=arn:aws:iam::<account>:oidc-provider/token.actions.githubusercontent.com`.
> The OIDC provider certificate thumbprints are included in the template;
> recreate the stack if AWS ever rotates GitHub's certificate and AWS reports
> a thumbprint mismatch.

Then read the role ARN:

```powershell
aws cloudformation describe-stacks --stack-name devsecops-github-oidc `
  --query "Stacks[0].Outputs[?OutputKey=='DeployRoleArn'].OutputValue" --output text
```

## Step 3 â€” Point GitHub at the role

Repo â†’ **Settings â†’ Secrets and variables â†’ Actions â†’ Variables** â†’ add two
**repository variables** (they are not secrets â€” they carry no credential):

| Variable | Value |
|---|---|
| `AWS_REGION` | the region you deployed to, e.g. `us-east-1` |
| `AWS_ASSUME_ROLE_ARN` | the `DeployRoleArn` output, e.g. `arn:aws:iam::123456789012:role/github-actions-devsecops-deploy` |

## Step 4 â€” Prove it

1. Commit + push these three files (the template, the probe workflow, this README).
2. Actions tab â†’ select **AWS OIDC Federation Test** â†’ **Run workflow**.
3. Open the run log: the **Print the assumed identity** step must print an ARN ending in
   `role/github-actions-devsecops-deploy`, with no `AccessDenied`.

That output is exactly the OIDC federation acceptance criterion: *`aws sts
assume-role-with-web-identity` succeeds from a test workflow run.*

## Notes for the EC2 instance and deploy job

- The EC2 instance you create MUST carry the tag `DevSecOps=pipeline3-app`
  (in the deploy region) â€” the SSM grant is tag-scoped, so an untagged
  instance is unreachable by design (and every other instance is, too).
- The instance also needs its own SSM-managed instance role
  (`AmazonSSMManagedInstanceCore`) for Run Command to reach it from the
  federated role; that is provisioned with the instance.
- Hardening: once the real deploy job lands in `ci.yml`, tighten the
  trust policy with `StringEquals "token.actions.githubusercontent.com:workflow": ci.yml`
  (stack update, no recreation) so no *other* workflow in the repo can assume
  the role. The probe kept its own workflow file precisely so this hardening
  is added with the deploy job, not before it.

## Troubleshooting

- `AccessDenied` on `cloudformation:DescribeStacks`/`CreateChangeSet`/etc.
  when running Step 2 â†’ your *local* AWS user (the one running the `aws`
  CLI, not the role being created) lacks CloudFormation/IAM permissions.
  Either attach `AdministratorAccess` temporarily, or attach the scoped
  bootstrap policy in `infra/aws/PROVISIONER_POLICY.md` â€” either way, remove
  it again once the stack + probe succeed.
- `AccessDenied` on `sts:AssumeRoleWithWebIdentity` â†’ stack params/trust policy
  mismatch: confirm `vars.AWS_ASSUME_ROLE_ARN` is the exact `DeployRoleArn`,
  and that the trigger was on `main`.
- `Token has expired` / audit errors â†’ the probe workflow must run from the
  repo's default branch; `id-token: write` must stay in `permissions`.
- Action error "Unable to locate credentials" â†’ `AWS_REGION` variable is
  empty/unset.
- Stack `CREATE_FAILED` on the OIDC provider â†’ an existing provider with the
  same URL already exists; reuse it with `CreateOidcProvider=false` (see Step 2).
- Wrong account â†’ re-run `aws sts get-caller-identity` before provisioning.
