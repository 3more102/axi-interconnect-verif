#!/usr/bin/env bash
# Exercise the actual mutation CLI with real Icarus and isolated catalogues.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cp -R rtl tb sim formal "$work/"
mkdir "$work/mutation"
cp mutation/run_mutations.sh "$work/mutation/"
grep '^M01|' mutation/mutations.txt > "$work/mutation/mutations.txt"
runner="$work/mutation/run_mutations.sh"

bash "$runner" M01 > "$work/pass.log"
grep -Eq '^M01 +sim +KILLED' "$work/pass.log"

failures=0
expect_rejection() {
    local diagnostic=$1
    shift
    if bash "$runner" "$@" > "$work/fail.log" 2>&1; then
        printf 'FAIL: runner accepted %s\n' "$*" >&2
        failures=$((failures + 1))
    elif ! grep -Eq "$diagnostic" "$work/fail.log"; then
        cat "$work/fail.log" >&2
        printf 'FAIL: runner rejected %s for the wrong reason\n' "$*" >&2
        failures=$((failures + 1))
    fi
}
expect_rejection 'Unknown mutation ID: MX' M01 MX

sed -i 's/tb_axi4_lite_slave:strobes,tb_axi4_lite_slave:random/nonexistent_bench:smoke/' \
    "$work/mutation/mutations.txt"
expect_rejection '^M01 +sim +BASEFAIL' M01
(( failures == 0 ))
