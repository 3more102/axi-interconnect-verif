#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/build/rtl_smoke"
mkdir -p "$BUILD"
iverilog -g2012 -s rtl_smoke_tb -o "$BUILD/rtl_smoke.vvp"   "$ROOT/rtl/axi_ucie_pkg.sv"   "$ROOT/rtl/axi_ucie_bridge.sv"   "$ROOT/rtl/ucie_responder_model.sv"   "$ROOT/tests/rtl_smoke_tb.sv"
vvp "$BUILD/rtl_smoke.vvp" +STALL_PCT=35 +SEED=20260920

for words in 1 3 1024 1025; do
  iverilog -g2012 -s rtl_memory_bounds_tb -P "rtl_memory_bounds_tb.MEM_WORDS=$words" \
    -o "$BUILD/bounds.vvp" "$ROOT/rtl/axi_ucie_pkg.sv" \
    "$ROOT/rtl/ucie_responder_model.sv" "$ROOT/tests/rtl_memory_bounds_tb.sv"
  vvp "$BUILD/bounds.vvp"
done
