#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$ROOT"

if command -v uv >/dev/null 2>&1; then
  uv venv .venv
  uv pip install --python .venv/bin/python -e .
else
  python -m venv .venv
  .venv/bin/python -m pip install -e .
fi

# Keep an independent uninstaller outside the project directory so Morrow can
# remove itself later even after the downloaded archive has been deleted.
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
APP_CONFIG_DIR="$CONFIG_HOME/morrow"
BIN_DIR="$HOME/.local/bin"
mkdir -p "$APP_CONFIG_DIR" "$BIN_DIR"
printf '%s\n' "$ROOT" > "$APP_CONFIG_DIR/install-root"
printf '%s\n' "$DATA_HOME/morrow" > "$APP_CONFIG_DIR/data-dir"
install -m 0755 "$ROOT/uninstall.sh" "$BIN_DIR/morrow-uninstall"
install -m 0755 "$ROOT/packaging/morrow-launch.sh" "$BIN_DIR/morrow-launch"

./packaging/install-desktop-entry.sh
printf '\nMorrow is installed. Launch it from the KDE application menu or run:\n  %s/morrow-launch\n' "$BIN_DIR"
printf 'Startup diagnostics are saved to: %s/morrow/morrow.log\n' "${XDG_STATE_HOME:-$HOME/.local/state}"
printf 'Uninstall later from Settings or run: %s\n' "$BIN_DIR/morrow-uninstall"
