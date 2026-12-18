#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT/source"
python -m pytest -q tests/test_coverage_guide.py

echo "Project 14 Python verification passed."
