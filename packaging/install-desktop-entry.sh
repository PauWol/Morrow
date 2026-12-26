#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
APP="$ROOT/.venv/bin/morrow"
APP_ID="org.morrow.morrow"
LAUNCHER="$HOME/.local/bin/morrow-launch"
ICON_SVG="$ROOT/assets/morrow.svg"
ICON_PNG="$ROOT/assets/morrow.png"
ICON_ROOT="$HOME/.local/share/icons/hicolor"
APP_DIR="$HOME/.local/share/applications"

if [[ ! -x "$APP" ]]; then
  echo "Morrow is not installed in its project environment yet." >&2
  echo "Run: cd '$ROOT' && uv venv && uv pip install -e ." >&2
  exit 1
fi
if [[ ! -x "$LAUNCHER" ]]; then
  echo "The stable Morrow launcher is missing. Run ./install.sh again." >&2
  exit 1
fi

mkdir -p "$APP_DIR" "$ICON_ROOT/scalable/apps" "$HOME/.local/share/pixmaps"
# A user-local hicolor theme needs its own index.theme. Do not overwrite an
# existing one because it may already be shared by other applications.
if [[ ! -f "$ICON_ROOT/index.theme" ]]; then
  install -m 0644 "$ROOT/packaging/hicolor-index.theme" "$ICON_ROOT/index.theme"
  : > "$ICON_ROOT/.morrow-created-index-theme"
fi

# Install icons using both the desktop-file ID and the short compatibility name.
install -m 0644 "$ICON_SVG" "$ICON_ROOT/scalable/apps/${APP_ID}.svg"
install -m 0644 "$ICON_SVG" "$ICON_ROOT/scalable/apps/morrow.svg"
install -m 0644 "$ICON_PNG" "$HOME/.local/share/pixmaps/morrow.png"
install -m 0644 "$ICON_PNG" "$HOME/.local/share/pixmaps/${APP_ID}.png"
for size in 16 24 32 48 64 96 128 256 512; do
  install -D -m 0644 "$ROOT/assets/icons/${size}x${size}.png" \
    "$ICON_ROOT/${size}x${size}/apps/${APP_ID}.png"
  install -D -m 0644 "$ROOT/assets/icons/${size}x${size}.png" \
    "$ICON_ROOT/${size}x${size}/apps/morrow.png"
done

# Quote the generated Exec path for desktop-entry paths that contain spaces.
EXEC_PATH="${LAUNCHER//\\/\\\\}"
EXEC_PATH="${EXEC_PATH//\"/\\\"}"
EXEC_PATH_SED="${EXEC_PATH//&/\\&}"
EXEC_PATH_SED="${EXEC_PATH_SED//|/\\|}"
sed \
  -e "s|^Exec=morrow$|Exec=\"${EXEC_PATH_SED}\"|" \
  -e "s|^Icon=.*$|Icon=${APP_ID}|" \
  "$ROOT/packaging/${APP_ID}.desktop" > "$APP_DIR/${APP_ID}.desktop"
# Remove older non-namespaced entries left by early Morrow versions.
rm -f -- "$APP_DIR/morrow.desktop"

update-desktop-database "$APP_DIR" 2>/dev/null || true
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$ICON_ROOT" >/dev/null 2>&1 || true
fi
if command -v kbuildsycoca6 >/dev/null 2>&1; then
  kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
elif command -v kbuildsycoca5 >/dev/null 2>&1; then
  kbuildsycoca5 --noincremental >/dev/null 2>&1 || true
fi
if command -v xdg-desktop-menu >/dev/null 2>&1; then
  xdg-desktop-menu forceupdate >/dev/null 2>&1 || true
fi
printf 'Installed %s.desktop with hicolor icon %s and diagnostic launcher %s.\n' \
  "$APP_ID" "$APP_ID" "$LAUNCHER"
