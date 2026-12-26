#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
if [[ ! -x .venv/bin/python ]]; then
  echo "No project environment found. Create it with: uv venv && uv pip install -e ." >&2
  exit 1
fi
exec .venv/bin/python -m morrow "$@"
