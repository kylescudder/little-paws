#!/usr/bin/env bash
set -euo pipefail
# App hook: no backend, telemetry or widget credentials belong in this game.
cp Config/Secrets.xcconfig.example Config/Secrets.xcconfig
