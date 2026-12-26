# .github/workflows/ — pipeline3 workflows

## `ci.yml` (entrypoint)

Triggers: `push`, `pull_request`, `workflow_dispatch` (with `use_clean_fixtures` and `simulate_broken_slack` rehearsal toggles).

Jobs:
1. `config` — loads `config/gate.config.env` into `$GITHUB_ENV` and job outputs; falls back to repo vars for `SONAR_PROJECT_KEY` / `SONAR_ORGANIZATION`.
2. `app-build-test` — optional; runs when `APP_BUILD_ENABLED=true`.
3. `gate` — calls `./.github/workflows/security-gate.yml` with the config + secrets.
4. `policy-gate-pass-rehearsal` / `policy-gate-negative-rehearsal` — manual verification runs.

## `security-gate.yml` (reusable `workflow_call`)

Inputs (see file for full list): `dockerfile`, `build_context`, `image_name`, `image_artifact_name`, `policy_path`, `gitleaks_config`, `sonar_project_key` (required), `sonar_organization` (required), `sonar_host_url`, `trivy_severity`, `publish_enabled`, `fly_deploy_enabled`, `fly_config`, `use_clean_fixtures`, `simulate_broken_slack`.

Secrets: `SONAR_TOKEN` (required), `SLACK_WEBHOOK_URL`, `FLY_API_TOKEN`.

Outputs: `decision` (`PASS`/`BLOCK`), `image_tag`.

Jobs: `docker-build` -> (`gitleaks-scan`, `sonarqube-scan`, `trivy-scan` in parallel) -> `policy-gate` -> `publish` (GHCR on PASS) -> `deploy-fly` (optional, on PASS).

## `aws-oidc-test.yml`

Manual dispatch probe for AWS OIDC trust/role/session; not required for the core gate.

## Secrets and Variables (Settings > Secrets and variables > Actions)

- Required secret: `SONAR_TOKEN`
- Optional secrets: `SLACK_WEBHOOK_URL`, `FLY_API_TOKEN`
- Recommended variables: `SONAR_PROJECT_KEY`, `SONAR_ORGANIZATION`

## Calling from another repository (Model B)

```yaml
jobs:
  gate:
    uses: <owner>/<this-repo>/.github/workflows/security-gate.yml@main
    with:
      image_name: my-app
      sonar_project_key: ${{ vars.SONAR_PROJECT_KEY }}
      sonar_organization: ${{ vars.SONAR_ORGANIZATION }}
    secrets:
      SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
```

See root [SETUP.md](../../SETUP.md).
