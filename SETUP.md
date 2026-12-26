# Setup Guide

This repository contains **pipeline3** — a reusable, policy-driven DevSecOps security gate for CI/CD (GitHub Actions). It builds your application image, scans it (Gitleaks + Trivy + SonarQube Cloud), evaluates findings against a version-controlled policy, and returns a single PASS/BLOCK decision. On PASS it can publish the exact scanned image to GHCR and optionally deploy it.

## What you configure (3-5 files + secrets)

| What | Where | Purpose |
|---|---|---|
| Gate config | [`config/gate.config.env`](config/gate.config.env) | Image name, Dockerfile/context, feature toggles (publish/deploy/build hook) |
| Security policy | [`security-policy/policy.yaml`](security-policy/policy.yaml) | PASS/BLOCK thresholds |
| Gitleaks config | [`security-scans/gitleaks.toml`](security-scans/gitleaks.toml) | Secret-scan rules/allowlists |
| Sonar config | [`sonar-project.properties`](sonar-project.properties) | SonarCloud project + source/test paths |
| App build hook (optional) | [`scripts/ci-build-test.sh`](scripts/ci-build-test.sh) | Your app build/test commands (when enabled) |
| Fly deploy config (optional) | `fly.toml` (copy from [`config/deploy.fly.toml.example`](config/deploy.fly.toml.example)) | Fly.io app settings |

## Quick start (adopt for your app)

1. **Add/point to your app** — ensure your repo has a working `Dockerfile` (or set its path in config).
2. **Edit `config/gate.config.env`** — set `APP_IMAGE_NAME`, `APP_DOCKERFILE`, `APP_BUILD_CONTEXT`. Enable `APP_BUILD_ENABLED` if you want the pipeline to run your build/tests first.
3. **Edit `sonar-project.properties`** — set `sonar.organization`, `sonar.projectKey`, `sonar.projectName`, `sonar.sources`, and exclusions for your stack; keep `sonar.organization`/`sonar.projectKey` consistent with `SONAR_ORGANIZATION`/`SONAR_PROJECT_KEY` so the SonarQube Cloud scan action and policy engine target the same project.
4. **Edit `security-policy/policy.yaml`** — set thresholds (defaults block secrets/critical/high).
5. **Set GitHub Actions secrets/variables** (repo Settings > Secrets and variables > Actions):
   - Secrets: `SONAR_TOKEN` (required), `SLACK_WEBHOOK_URL` (optional), `FLY_API_TOKEN` (optional, only for Fly deploy)
   - Variables: `SONAR_PROJECT_KEY`, `SONAR_ORGANIZATION` (recommended; can also be passed via workflow inputs)
6. **(Optional) Enable app build hook** — set `APP_BUILD_ENABLED=true` in `config/gate.config.env` and edit `scripts/ci-build-test.sh`.
7. **(Optional) Enable Fly deploy** — copy `config/deploy.fly.toml.example` to `fly.toml`, set `FLY_DEPLOY_ENABLED=true`, add `FLY_API_TOKEN` secret.
8. Push / open a PR — the gate runs automatically (`.github/workflows/ci.yml`).

## How it runs

`ci.yml` loads `config/gate.config.env`, optionally runs your build/test hook, then calls the reusable gate workflow (`.github/workflows/security-gate.yml`) which runs: **docker-build -> (gitleaks, trivy, sonarqube in parallel) -> policy-gate -> (publish to GHCR on PASS) -> (optional Fly deploy on PASS)**. The policy engine is fail-closed: missing/malformed/unreachable scan evidence => BLOCK.

## Reusable workflow (Model B)

Other repos can call the gate directly:

```yaml
jobs:
  gate:
    uses: <owner>/<this-repo>/.github/workflows/security-gate.yml@main
    with:
      image_name: my-app
      dockerfile: Dockerfile
      build_context: .
      sonar_project_key: ${{ vars.SONAR_PROJECT_KEY }}
      sonar_organization: ${{ vars.SONAR_ORGANIZATION }}
      publish_enabled: true
    secrets:
      SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
      SLACK_WEBHOOK_URL: ${{ secrets.SLACK_WEBHOOK_URL }}
```

## Detailed setup guides

- [config/SETUP.md](config/SETUP.md) — gate configuration values
- [security-policy/SETUP.md](security-policy/SETUP.md) — policy thresholds & engine
- [security-scans/SETUP.md](security-scans/SETUP.md) — gitleaks configuration
- [scripts/SETUP.md](scripts/SETUP.md) — app build/test hook
- [.github/workflows/SETUP.md](.github/workflows/SETUP.md) — workflows, secrets/vars, reusable usage
- [infra/flyio/SETUP.md](infra/flyio/SETUP.md) — optional Fly.io deploy
- [infra/aws/SETUP.md](infra/aws/SETUP.md) — optional AWS OIDC/EC2 path (template)

## Local checks

```bash
pip install -r security-policy/requirements.txt pytest
python -m pytest security-policy/tests -q
bash security-policy/scripts/rehearse-negative-cases.sh
```

## Notes

- Keep secrets out of git; use GitHub Secrets/Variables.
- The gate is fail-closed by design.
- `deploy-fly` and AWS are optional deployment targets; the core gate is build+scan+decide+publish.
