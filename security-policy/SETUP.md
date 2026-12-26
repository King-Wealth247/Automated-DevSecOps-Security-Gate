# security-policy/ — thresholds, engine, and reports

This directory is the app-agnostic decision core of **pipeline3**. The `policy-gate` job runs `security-policy/policy_engine.py` with normalized reports from Gitleaks, Trivy, and SonarQube Cloud and produces one PASS/BLOCK decision.

## Edit `policy.yaml` (version-controlled thresholds)

```yaml
security_policy:
  secrets:
    allowed: 0
  critical_vulnerabilities:
    allowed: 0
  high_vulnerabilities:
    allowed: 0
  medium_vulnerabilities:
    allowed: null
  low_vulnerabilities:
    allowed: null
```

- A number: BLOCK if found count exceeds it.
- `null`: never blocks on its own (report-only).
- A severity with no entry defaults to zero-tolerance (fail-closed).

Defaults block **any** unapproved secret, critical, or high finding.

## Engine

`policy_engine.py` is called by `.github/workflows/security-gate.yml`:

```bash
python security-policy/policy_engine.py \
  --gitleaks <gitleaks.json> \
  --trivy <trivy.json> \
  --sonar-project-key <key> --sonar-organization <org> --sonar-token <token> \
  --policy security-policy/policy.yaml \
  --report-out security-policy/reports/security-report.md
```

- `parsers/` normalizes Gitleaks, Trivy, and SonarQube findings.
- `evaluators/policy_evaluator.py` compares normalized counts to `policy.yaml`.
- `report.py` writes the Markdown report.
- `tests/` holds pytest fixtures/cases; `scripts/rehearse-negative-cases.sh` rehearses fail-closed behavior locally.

## Run locally

```bash
pip install -r security-policy/requirements.txt pytest
python -m pytest security-policy/tests -q
bash security-policy/scripts/rehearse-negative-cases.sh
```

See root [SETUP.md](../SETUP.md).
