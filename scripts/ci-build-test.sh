#!/usr/bin/env bash
# App-provided build/test hook used by .github/workflows/ci.yml when APP_BUILD_ENABLED=true.
# Replace the contents with your application's build and test commands.
# This script runs from APP_BUILD_WORKDIR (default: repo root).
set -euo pipefail

echo "No app build/test commands configured."
echo "Edit scripts/ci-build-test.sh and set APP_BUILD_ENABLED=true in config/gate.config.env."
exit 1
