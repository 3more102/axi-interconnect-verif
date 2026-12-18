#!/usr/bin/env bash
set -eu
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
mkdir "$t/logs" "$t/custom logs"
cp "$(dirname "$0")/report.sh" "$t/report.sh"
printf '%s\n' '=== TEST PASSED: smoke ===' > "$t/logs/tb__smoke.log"
printf '%s\n' 'run failed' > "$t/custom logs/tb__smoke.log"
if bash "$t/report.sh" "$t/custom logs" > "$t/result"; then
    cat "$t/result"
    exit 1
fi
grep -q '0/1 PASSED' "$t/result"
bash "$t/report.sh" | grep -q '1/1 PASSED'
