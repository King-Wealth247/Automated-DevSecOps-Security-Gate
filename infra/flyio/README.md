# infra/flyio/ — optional Fly.io deployment

Fly.io is an **optional** deploy target. See [SETUP.md](./SETUP.md) for the configuration steps and [`config/deploy.fly.toml.example`](../../config/deploy.fly.toml.example) for the config template.

The gate never rebuilds on Fly: `deploy-fly` deploys the exact image built by `docker-build`, scanned by Trivy, and published to GHCR on a `PASS` (`flyctl deploy --image ...`). Keep **no `[build]` section** in `fly.toml`.

## Prerequisites

- A Fly.io app and deploy token (`FLY_API_TOKEN` GitHub Actions secret).
- GHCR package visibility compatible with Fly (public package, or `REGISTRY_AUTH_TOKEN` on Fly for a private package).
- `fly.toml` at the repo root (or `FLY_CONFIG` pointing to it) with `app` and `internal_port` matching your container's `EXPOSE`.

## Enable

1. Set `FLY_DEPLOY_ENABLED=true` and `PUBLISH_ENABLED=true` in `config/gate.config.env`.
2. Copy `config/deploy.fly.toml.example` to `fly.toml`, set `app` and `internal_port`.
3. Add `FLY_API_TOKEN` as a GitHub Actions secret.

`deploy-fly` runs only on a `PASS` decision with successful `docker-build` and `publish`.

## Troubleshooting

- `flyctl deploy` cannot pull the image → GHCR package is private and Fly lacks registry auth.
- App crashes → check `flyctl logs --app <your-app>`.
- Site 502s → `internal_port` in `fly.toml` must match the container's `EXPOSE` port.

See [SETUP.md](./SETUP.md), [config/SETUP.md](../../config/SETUP.md), and root [SETUP.md](../../SETUP.md).
