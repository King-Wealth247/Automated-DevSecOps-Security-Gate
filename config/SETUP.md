# config/ — gate configuration

Edit `gate.config.env` to point the gate at your application. It is sourced by the `config` job in `.github/workflows/ci.yml` and exported into `$GITHUB_ENV` / job outputs.

## `gate.config.env` values

| Key | Default | Meaning |
|---|---|---|
| `APP_DOCKERFILE` | `Dockerfile` | Path to your Dockerfile (relative to repo root) |
| `APP_BUILD_CONTEXT` | `.` | Docker build context directory |
| `APP_IMAGE_NAME` | `app` | Image name (workflow builds `ghcr.io/<owner>/<APP_IMAGE_NAME>:<sha>`) |
| `IMAGE_ARTIFACT_NAME` | `app-image` | Artifact name used to pass the image between jobs |
| `APP_BUILD_ENABLED` | `false` | Set `true` to run `APP_BUILD_SCRIPT` before the gate |
| `APP_BUILD_SCRIPT` | `scripts/ci-build-test.sh` | Your build/test hook script |
| `APP_BUILD_WORKDIR` | `.` | Working directory for the hook |
| `PUBLISH_ENABLED` | `true` | Push the exact scanned image to GHCR on PASS |
| `FLY_DEPLOY_ENABLED` | `false` | Optional Fly.io deploy on PASS (requires `FLY_API_TOKEN`) |
| `FLY_CONFIG` | `fly.toml` | Path to Fly config (only when enabled) |
| `POLICY_PATH` | `security-policy/policy.yaml` | Policy thresholds file |
| `GITLEAKS_CONFIG` | `security-scans/gitleaks.toml` | Gitleaks rules file |
| `TRIVY_SEVERITY` | `CRITICAL,HIGH,MEDIUM,LOW` | Severities Trivy reports |
| `SONAR_PROJECT_KEY` / `SONAR_ORGANIZATION` / `SONAR_HOST_URL` | (empty) | Optional; if unset, `ci.yml` uses repo Variables `vars.SONAR_PROJECT_KEY`, `vars.SONAR_ORGANIZATION`, and default `https://sonarcloud.io` |

## Secrets / Variables (NOT in this file)

- **Secrets:** `SONAR_TOKEN` (required), `SLACK_WEBHOOK_URL`, `FLY_API_TOKEN`
- **Variables:** `SONAR_PROJECT_KEY`, `SONAR_ORGANIZATION`

## Fly config template

Copy `deploy.fly.toml.example` to `fly.toml`, set `app`, `internal_port` (matching your container's `EXPOSE`), and VM size. Keep **no `[build]` section** so the gate deploys the exact scanned image (`--image`).

See the root [SETUP.md](../SETUP.md) for the full adoption flow.
