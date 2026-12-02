#!/usr/bin/env bash
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FIXTURE_ROOT="$(mktemp -d /private/tmp/stats-widget-installer-fixtures.XXXXXX)"
trap 'rm -rf "$FIXTURE_ROOT"' EXIT
FIXTURE_BUILD="$FIXTURE_ROOT/build.noindex"
mkdir "$FIXTURE_BUILD"
cat "$REPO_ROOT/scripts/install-local-app.swift" "$REPO_ROOT/scripts/tests/local-app-replacement-fixtures.swift" > "$FIXTURE_BUILD/main.swift"
/usr/bin/swiftc -D INSTALLER_FIXTURES "$FIXTURE_BUILD/main.swift" -o "$FIXTURE_BUILD/fixtures"
"$FIXTURE_BUILD/fixtures"
