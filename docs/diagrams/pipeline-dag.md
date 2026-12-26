# Pipeline Job Graph

Current `.github/workflows/ci.yml` job DAG calling the reusable
`.github/workflows/security-gate.yml`. GitHub renders Mermaid natively — open this file
on GitHub, not raw, to see it.

```mermaid
flowchart TD
    trigger(["push / pull_request /<br/>workflow_dispatch"])

    trigger --> cfg["config<br/><i>Load config/gate.config.env</i>"]
    cfg --> bt["app-build-test<br/><i>Optional app build/test hook</i><br/>APP_BUILD_ENABLED"]
    cfg --> gate["gate<br/><i>Calls reusable security-gate.yml</i>"]
    bt --> gate

    subgraph G["security-gate.yml (workflow_call)"]
        db["docker-build<br/><i>Build Docker Image</i><br/>builds once, uploads artifact"]
        gl["gitleaks-scan<br/><i>Gitleaks (Secrets Scan)</i>"]
        sq["sonarqube-scan<br/><i>SonarQube Cloud</i>"]
        tv["trivy-scan<br/><i>Trivy (Container Image Scan)</i><br/>loads docker-build artifact,<br/>verifies image ID"]
        pg["policy-gate<br/><i>Security Policy Gate (Python Engine)</i><br/><b>if: always()</b> — fail-closed decision"]
        pub["publish<br/><i>Publish to GHCR (PASS only)</i><br/>loads artifact, re-verifies image ID"]
        dep["deploy-fly<br/><i>Optional Fly.io Deploy (PASS only)</i><br/>deploys exact published image"]

        db --> tv
        gl --> pg
        tv --> pg
        sq --> pg
        pg -->|"decision output"| pub
        db --> pub
        pg --> dep
        pub --> dep
    end

    gate --> db

    trigger -.->|"workflow_dispatch only"| pr["policy-gate-pass-rehearsal<br/>engine + policy.yaml vs. clean fixtures"]
    trigger -.->|"workflow_dispatch only"| nr["policy-gate-negative-rehearsal<br/>fail-closed + determinism checks"]

    classDef gate fill:#5b3fd6,stroke:#3d2a99,color:#fff
    classDef opt stroke-dasharray: 5 5
    class pg gate
    class bt,dep opt
```

## Job-by-job summary

| Job | Trigger | Depends on | Purpose |
|---|---|---|---|
| `config` | every run | — | Loads `config/gate.config.env` into `$GITHUB_ENV` and job outputs; falls back to repo vars for Sonar identity |
| `app-build-test` | `APP_BUILD_ENABLED=true` | `config` | Runs the app's build/test hook (`scripts/ci-build-test.sh` by default) |
| `gate` | every run | `config`, `app-build-test` (success or skipped) | Calls reusable `security-gate.yml` |
| `docker-build` | every run | — (inside gate) | Builds image **once**; saves 1-day artifact with image ID output |
| `gitleaks-scan` | every run | — (inside gate) | Secret scanning; report-only (blocking happens in `policy-gate`) |
| `sonarqube-scan` | every run | — (inside gate) | SonarQube Cloud static analysis + Quality Gate wait (report-only) |
| `trivy-scan` | every run | `docker-build` | Loads and **re-verifies** the exact image `docker-build` built before scanning |
| `policy-gate` | every run | `gitleaks-scan`, `trivy-scan`, `sonarqube-scan` (`if: always()`) | Runs `policy_engine.py` against `policy.yaml`; single PASS/BLOCK decision |
| `publish` | `publish_enabled` | `policy-gate`, `docker-build` | On PASS: loads and **re-verifies** the scanned image, pushes to GHCR |
| `deploy-fly` | `fly_deploy_enabled` | `policy-gate`, `publish`, `docker-build` | On PASS: deploys exact published image to Fly.io (`--image`) |
| `policy-gate-pass-rehearsal` | `workflow_dispatch` only | — | Engine + `policy.yaml` vs. clean fixtures → PASS |
| `policy-gate-negative-rehearsal` | `workflow_dispatch` only | — | Fail-closed behavior and determinism through the real CLI |

## Why `publish`/`deploy-fly` use explicit `!cancelled()` + `.result` checks

GitHub Actions silently ANDs an invisible `&& success()` onto any job `if:` that doesn't
call `always()`/`success()`/`failure()`/`cancelled()` — and that `success()` spans the
**whole ancestor chain**, not just direct `needs`. `policy-gate` shields itself with
`if: always()` so it decides even when a scanner job fails; downstream jobs therefore use
`!cancelled()` plus explicit `.result == 'success'` checks to preserve the real gate
(`decision == 'PASS'`) without being skipped by an upstream scanner failure.

## Image identity, end to end

The image `trivy-scan` scans and `publish` pushes is **provably the same image**
`docker-build` built:

```mermaid
sequenceDiagram
    participant DB as docker-build
    participant AF as GitHub Artifact<br/>(image_artifact_name, 1-day retention)
    participant TV as trivy-scan
    participant PB as publish

    DB->>DB: docker build → image ID (sha256:...)
    DB->>AF: docker save | gzip → upload
    DB-->>TV: job output: image_id
    DB-->>PB: job output: image_id
    AF->>TV: download artifact
    TV->>TV: gunzip | docker load
    TV->>TV: docker image inspect → compare ID
    Note over TV: mismatch → exit 1<br/>(refuses to scan a different image)
    AF->>PB: download artifact
    PB->>PB: gunzip | docker load
    PB->>PB: docker image inspect → compare ID
    Note over PB: mismatch → exit 1<br/>(refuses to publish a different image)
```
