# infra/flyio/ — optional Fly.io deployment

Fly.io is an **optional** deploy target for the gate. The gate never builds on Fly; it deploys the exact image that was built, scanned, and published to GHCR on a `PASS`.

## Setup

1. Add `FLY_API_TOKEN` as a GitHub Actions secret.
2. Copy `config/deploy.fly.toml.example` to `fly.toml` at the repo root (or set `FLY_CONFIG` in `config/gate.config.env`).
3. Edit `fly.toml`:
   - `app = "your-fly-app-name"` (create the app first with `flyctl apps create`, or let `flyctl deploy` create it).
   - `internal_port` must match your container's `EXPOSE` port.
   - Keep **no `[build]` section** — deployment uses `--image`.
4. Set `FLY_DEPLOY_ENABLED=true` in `config/gate.config.env` and `PUBLISH_ENABLED=true` (Fly pulls from GHCR).

`deploy-fly` runs only when `policy-gate` outputs `PASS`, `publish` succeeded, `docker-build` succeeded, and the workflow was not cancelled.

See [config/SETUP.md](../../config/SETUP.md) and root [SETUP.md](../../SETUP.md).
