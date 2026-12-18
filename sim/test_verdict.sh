#!/usr/bin/env bash
# Exercise the real smoke bench through a simulator wrapper that fails after
# forwarding its genuine PASS output.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export REAL_VVP
REAL_VVP=$(command -v "${VVP:-vvp}")
cat > "$tmp/late-failure" <<'WRAPPER'
#!/bin/sh
"$REAL_VVP" "$@" || exit "$?"
exit 7
WRAPPER
chmod +x "$tmp/late-failure"
make --no-print-directory run BUILD="$tmp/build" LOGS="$tmp/ok" VVP="$REAL_VVP"
if make --no-print-directory run BUILD="$tmp/build" LOGS="$tmp/bad" VVP="$tmp/late-failure"; then
    echo 'ERROR: make run accepted a nonzero simulator exit' >&2
    exit 1
fi
# The aggregate report must also reject the same genuine PASS + late failure.
mkdir -p "$tmp/report"
cp report.sh "$tmp/report/"
cp -r "$tmp/bad" "$tmp/report/logs"
if bash "$tmp/report/report.sh"; then
    echo 'ERROR: aggregate report accepted a nonzero simulator exit' >&2
    exit 1
fi
