# scripts/ — app build/test hook

`ci-build-test.sh` lets your application define its own build and test steps while keeping the security gate app-agnostic.

## Enable it

1. Edit `scripts/ci-build-test.sh` with your app's build/test commands.
2. Set `APP_BUILD_ENABLED=true` in `config/gate.config.env` (optionally set `APP_BUILD_SCRIPT` and `APP_BUILD_WORKDIR`).

The `app-build-test` job in `.github/workflows/ci.yml` runs this script before the gate if enabled; otherwise it is skipped and the gate starts directly from `docker-build`.

## Default placeholder

The shipped script exits `1` on purpose so an adopter must configure it before enabling.

Example (Node.js):

```bash
#!/usr/bin/env bash
set -euo pipefail
npm ci
npm test
npm run build
```

The security gate rebuilds the Docker image itself from `APP_DOCKERFILE` + `APP_BUILD_CONTEXT`; the hook is for unit/integration tests and any pre-build steps you need.

Also see [config/SETUP.md](../config/SETUP.md) and root [SETUP.md](../SETUP.md).
