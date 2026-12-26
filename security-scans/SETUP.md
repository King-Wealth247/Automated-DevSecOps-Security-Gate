# security-scans/ — Gitleaks configuration

`gitleaks.toml` defines secret-detection behavior for the `gitleaks-scan` job. Keep it in the repository so rules and allowlists are version-controlled.

## Current config

- `title = "pipeline3 Gitleaks Configuration"`
- `useDefault = true` (all built-in Gitleaks rules)
- No custom allowlist by default: **any** detected secret blocks the gate (`secretScanning.gitleaks.maxFindings: 0` in `security-policy/policy.yaml`).

## Adding an allowlist (only for verified test fixtures)

```toml
[allowlist]
description = "Verified non-production test fixtures only"
paths = ['''^security-policy/tests/fixtures/''']
regexes = ['''example-fake-token-[A-Za-z0-9]+''']
```

Never allowlist real credentials or broad paths. Prefer removing/seeding fake values only in `security-policy/tests/fixtures/`.

Adjust `GITLEAKS_CONFIG` in `config/gate.config.env` if you relocate this file.

See root [SETUP.md](../SETUP.md).
