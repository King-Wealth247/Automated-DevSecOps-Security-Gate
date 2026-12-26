# pipeline3 — Reusable DevSecOps Security Gate

**Policy-driven CI/CD deployment gate for any containerized app**

pipeline3 builds your Docker image once, scans it with Gitleaks, Trivy, and SonarQube Cloud, evaluates the combined findings against a version-controlled policy, and returns a single deterministic **PASS/BLOCK** decision. On PASS it can publish the exact scanned image to GHCR and optionally deploy it.

Start with [`SETUP.md`](./SETUP.md).

## Purpose

CI/CD automates build and deployment, but the "is this safe to ship?" decision is often still manual across differently-formatted scanner reports. pipeline3 does not replace the scanners; it **enforces** their combined output through a fail-closed policy engine so missing, malformed, or unreachable evidence results in BLOCK.

No sample application is vendored. You bring your own `Dockerfile` and build/test hook.

## Architecture

```
Developer → GitHub (push / PR)
    → GitHub Actions (ci.yml)
        → load config/gate.config.env
        → optional app build/test hook
        → reusable security-gate.yml
            → docker-build (once, saved as artifact)
            → Security Scanners (parallel: Gitleaks · SonarQube Cloud · Trivy)
            → Security Policy Engine (normalize → evaluate policy.yaml → decide)
                → PASS → publish exact scanned image to GHCR → optional deploy
                → BLOCK → image discarded → report + optional Slack notification
```

See [`SETUP.md`](./SETUP.md) for setup guides and [`.github/workflows/SETUP.md`](./.github/workflows/SETUP.md) for workflow details.

## Repository Structure

```
DevSecOps-Pipeline/
├── SETUP.md                 Root adoption guide (links to all sub-guides)
├── config/                  gate.config.env + deploy.fly.toml.example + SETUP.md
├── .github/workflows/       ci.yml, reusable security-gate.yml, aws-oidc-test.yml, SETUP.md
├── security-policy/         policy.yaml, Python engine, parsers/evaluators, tests, SETUP.md
├── security-scans/          gitleaks.toml + SETUP.md
├── scripts/                 ci-build-test.sh + SETUP.md
├── sonar-project.properties SonarQube Cloud scanner template
├── infra/                   Optional AWS OIDC and Fly.io deployment templates
├── reports/                 Generated scan/security reports (local, gitignored)
└── README.md
```

## Prerequisites

| Tool | Purpose |
|---|---|
| Git | Version control |
| Docker | Build the application image |
| Python 3.x | Local policy-engine tests |
| GitHub account + GitHub Container Registry | CI/CD + image publishing |
| SonarQube Cloud account + token | Static analysis / Quality Gate |
| Slack workspace (optional) | Pipeline notifications |
| Fly.io or AWS account (optional) | Optional deploy targets |

## Quick start

1. Set `APP_DOCKERFILE`, `APP_BUILD_CONTEXT`, `APP_IMAGE_NAME` in `config/gate.config.env`.
2. Edit `sonar-project.properties` with your SonarCloud org/project key and source paths.
3. Review thresholds in `security-policy/policy.yaml` and rules in `security-scans/gitleaks.toml`.
4. Add secrets/vars in GitHub: `SONAR_TOKEN` (secret), `SONAR_PROJECT_KEY` + `SONAR_ORGANIZATION` (vars); optionally `SLACK_WEBHOOK_URL`, `FLY_API_TOKEN`.
5. (Optional) Enable `APP_BUILD_ENABLED=true` and edit `scripts/ci-build-test.sh`.
6. Push or open a PR.

See [`SETUP.md`](./SETUP.md) for the full walkthrough, including reusable `workflow_call` usage from other repos.

## Local checks

```bash
pip install -r security-policy/requirements.txt pytest
python -m pytest security-policy/tests -q
bash security-policy/scripts/rehearse-negative-cases.sh
```

## Notes

No third-party application source is bundled; adopters configure their own app via `config/gate.config.env`.
