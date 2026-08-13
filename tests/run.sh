#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
INPUT=$(mktemp --suffix=.md)
trap 'rm -f "$INPUT"' EXIT
nvim --headless -u "$ROOT/init.lua" "$INPUT" -l "$ROOT/tests/headless.lua" -c 'qa!'
