#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${IVERILOG:-iverilog}" -g2001 -s pc11_boundary -o "$tmp/check.vvp" \
    ../tb/axi4_protocol_checker.v ../tb/pc11_boundary.v
"${VVP:-vvp}" "$tmp/check.vvp" > "$tmp/result"
cat "$tmp/result"
grep -Fxq 'PC11 monitor boundary: 144/144 cases passed' "$tmp/result"
