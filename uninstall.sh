#!/usr/bin/env bash
set -euo pipefail

APP_ID="org.morrow.morrow"
HOME_DIR="${HOME:?HOME must be set to uninstall Morrow}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME_DIR/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME_DIR/.local/share}"
CACHE_HOME="${XDG_CACHE_HOME:-$HOME_DIR/.cache}"
STATE_HOME="${XDG_STATE_HOME:-$HOME_DIR/.local/state}"
APP_CONFIG_DIR="$CONFIG_HOME/morrow"
INSTALL_ROOT_FILE="$APP_CONFIG_DIR/install-root"
DATA_DIR_FILE="$APP_CONFIG_DIR/data-dir"
BIN_DIR="$HOME_DIR/.local/bin"
HELPER_PATH="$BIN_DIR/morrow-uninstall"
LAUNCHER_PATH="$BIN_DIR/morrow-launch"
APP_DIR="$HOME_DIR/.local/share/applications"
ICON_ROOT="$HOME_DIR/.local/share/icons/hicolor"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT=""
DELETE_DATA=""
WAIT_PID=""
ASSUME_YES=0

usage() {
  cat <<'USAGE'
Usage: ./uninstall.sh [--delete-data | --keep-data] [--yes] [--wait-pid PID]

  --delete-data   Also remove local learning history, goals, tasks and rewards.
  --keep-data     Keep the local learning database for a later reinstall.
  --yes           Skip the final typed confirmation (use only after explicit confirmation).
  --wait-pid PID  Wait for the running Morrow process to exit before deleting its files.
USAGE
}

while (($#)); do
  case "$1" in
    --delete-data) DELETE_DATA=1 ;;
    --keep-data) DELETE_DATA=0 ;;
    --yes) ASSUME_YES=1 ;;
    --wait-pid)
      shift
      [[ $# -gt 0 ]] || { usage >&2; exit 2; }
      WAIT_PID="$1"
      ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

# When launched from the extracted project, prefer that exact directory.
# The installed helper instead reads the root recorded by install.sh.
if [[ -f "$SCRIPT_DIR/pyproject.toml" ]]; then
  ROOT="$SCRIPT_DIR"
elif [[ -f "$INSTALL_ROOT_FILE" ]]; then
  ROOT="$(cat -- "$INSTALL_ROOT_FILE")"
fi

ROOT_OK=0
if [[ -n "$ROOT" ]]; then
  ROOT="$(realpath -m -- "$ROOT")"
  if [[ -f "$ROOT/pyproject.toml" \
        && -f "$ROOT/install.sh" \
        && -f "$ROOT/src/morrow/__main__.py" \
        && "$ROOT" != "/" \
        && "$ROOT" != "$HOME_DIR" ]] \
      && grep -q '^name = "morrow-focus"$' "$ROOT/pyproject.toml"; then
    ROOT_OK=1
  else
    echo "The recorded Morrow project directory is missing or failed its safety check; it will not be deleted." >&2
    ROOT=""
  fi
fi

if [[ -z "$DELETE_DATA" ]]; then
  if [[ -t 0 ]]; then
    read -r -p "Also delete all local Morrow learning data? [Y/n] " answer
    case "${answer,,}" in
      n|no) DELETE_DATA=0 ;;
      *) DELETE_DATA=1 ;;
    esac
  else
    echo "Choose --delete-data or --keep-data when running without a terminal." >&2
    exit 2
  fi
fi

if [[ "$ASSUME_YES" -ne 1 ]]; then
  echo
  echo "This removes Morrow's application files, launcher, icons and user configuration."
  if [[ "$DELETE_DATA" -eq 1 ]]; then
    echo "It will ALSO permanently delete your learning history and reward balance."
  else
    echo "Your learning database will be kept for a later reinstall."
  fi
  echo
  read -r -p "Type UNINSTALL to continue: " confirmation
  [[ "$confirmation" == "UNINSTALL" ]] || { echo "Uninstall cancelled."; exit 1; }
fi

if [[ -n "$WAIT_PID" ]]; then
  [[ "$WAIT_PID" =~ ^[0-9]+$ ]] || { echo "Invalid PID: $WAIT_PID" >&2; exit 2; }
  while kill -0 "$WAIT_PID" 2>/dev/null; do
    sleep 0.25
  done
fi

# Remove KDE application registration and every icon size installed by Morrow.
rm -f -- "$APP_DIR/${APP_ID}.desktop" "$APP_DIR/morrow.desktop"
for size in 16 24 32 48 64 96 128 256 512; do
  rm -f -- "$ICON_ROOT/${size}x${size}/apps/${APP_ID}.png"
  rm -f -- "$ICON_ROOT/${size}x${size}/apps/morrow.png"
done
rm -f -- "$ICON_ROOT/scalable/apps/${APP_ID}.svg" "$ICON_ROOT/scalable/apps/morrow.svg"
rm -f -- "$HOME_DIR/.local/share/pixmaps/${APP_ID}.png" "$HOME_DIR/.local/share/pixmaps/morrow.png"

# If Morrow created the user-local hicolor index, remove it only when no other
# application has since placed icons in that shared theme directory.
if [[ -f "$ICON_ROOT/.morrow-created-index-theme" ]]; then
  rm -f -- "$ICON_ROOT/.morrow-created-index-theme"
  OTHER_ICON_FILES="$(find "$ICON_ROOT" -type f \
    ! -name 'index.theme' ! -name 'icon-theme.cache' \
    ! -name '*.morrow-remove-check' -print -quit 2>/dev/null)"
  if [[ -z "$OTHER_ICON_FILES" ]]; then
    rm -f -- "$ICON_ROOT/index.theme" "$ICON_ROOT/icon-theme.cache"
    find "$ICON_ROOT" -depth -type d -empty -delete 2>/dev/null || true
  fi
fi

# Read the recorded data location before removing the Morrow config directory.
RECORDED_DATA_DIR=""
if [[ -f "$DATA_DIR_FILE" ]]; then
  RECORDED_DATA_DIR="$(cat -- "$DATA_DIR_FILE")"
fi

# Remove Morrow's app-owned cache/config/state directories. Do not touch unrelated files.
rm -rf -- "$CONFIG_HOME/morrow" "$CONFIG_HOME/Morrow"
rm -rf -- "$CACHE_HOME/morrow" "$CACHE_HOME/Morrow"
rm -rf -- "$STATE_HOME/morrow" "$STATE_HOME/Morrow"

if [[ "$DELETE_DATA" -eq 1 ]]; then
  # Include both the recorded location and current/default XDG locations to clean
  # up installs made before XDG_DATA_HOME was changed.
  for candidate in "$RECORDED_DATA_DIR" "$DATA_HOME/morrow" "$HOME_DIR/.local/share/morrow"; do
    [[ -n "$candidate" ]] || continue
    candidate="$(realpath -m -- "$candidate")"
    if [[ "$(basename -- "$candidate")" == "morrow" && "$candidate" != "/" && "$candidate" != "$HOME_DIR" ]]; then
      rm -rf -- "$candidate"
    fi
  done
fi

# Remove the persistent helper itself. It is safe to unlink while this copy runs.
rm -f -- "$HELPER_PATH" "$LAUNCHER_PATH"

# Remove a user-local command only when it is a symlink into this Morrow project.
LOCAL_MORROW="$BIN_DIR/morrow"
if [[ -L "$LOCAL_MORROW" && "$ROOT_OK" -eq 1 ]]; then
  LINK_TARGET="$(realpath -m -- "$LOCAL_MORROW")"
  case "$LINK_TARGET" in "$ROOT"/*) rm -f -- "$LOCAL_MORROW" ;; esac
fi

# The project is deleted last because this script may be running from that folder.
if [[ "$ROOT_OK" -eq 1 ]]; then
  cd -- "$HOME_DIR"
  rm -rf -- "$ROOT"
fi

update-desktop-database "$APP_DIR" 2>/dev/null || true
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$ICON_ROOT" >/dev/null 2>&1 || true
fi
if command -v kbuildsycoca6 >/dev/null 2>&1; then
  kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
elif command -v kbuildsycoca5 >/dev/null 2>&1; then
  kbuildsycoca5 --noincremental >/dev/null 2>&1 || true
fi

printf '\nMorrow has been removed.\n'
if [[ "$DELETE_DATA" -eq 1 ]]; then
  printf 'Application files and local learning data were deleted.\n'
else
  printf 'Application files were deleted. Your learning database was kept in %s/morrow.\n' "$DATA_HOME"
fi
