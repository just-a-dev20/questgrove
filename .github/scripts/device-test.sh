#!/usr/bin/env bash
# Runs the app on a running emulator or simulator against the real server.
# usage: device-test.sh android|ios <device id>
set -euo pipefail
platform=$1 device=$2
cd "$(dirname "$0")/../.."
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT

python3 app/integration_test/host.py "$platform" screenshots >host.log 2>&1 &
(
  cd server
  dart pub get --enforce-lockfile
  export DATABASE_PATH="$(mktemp -d)/grove.db"
  export OPENROUTER_API_KEY=stand-in OPENROUTER_URL=http://127.0.0.1:9000/chat
  exec dart run bin/server.dart
) >server.log 2>&1 &
curl --silent --show-error --fail --retry 60 --retry-all-errors --retry-delay 2 --retry-max-time 180 \
  --output /dev/null http://127.0.0.1:8080/healthz

(cd app && flutter test integration_test/app_test.dart -d "$device") || {
  tail -n 50 server.log
  tail -n 50 host.log
  exit 1
}
