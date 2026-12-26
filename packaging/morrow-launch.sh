#!/usr/bin/env bash
# Stable KDE launcher: sanitizes foreign Qt paths and records startup diagnostics.
set +e

HOME_DIR="${HOME:?HOME must be set}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME_DIR/.config}"
STATE_HOME="${XDG_STATE_HOME:-$HOME_DIR/.local/state}"
ROOT_FILE="$CONFIG_HOME/morrow/install-root"
LOG_DIR="$STATE_HOME/morrow"
LOG_FILE="$LOG_DIR/morrow.log"

mkdir -p "$LOG_DIR" 2>/dev/null || true
if [[ -f "$LOG_FILE" && $(wc -c < "$LOG_FILE" 2>/dev/null || echo 0) -gt 2097152 ]]; then
  mv -f -- "$LOG_FILE" "$LOG_FILE.1" 2>/dev/null || true
fi

show_error() {
  local message="$1"
  if command -v kdialog >/dev/null 2>&1; then
    kdialog --title "Morrow could not start" --error "$message" >/dev/null 2>&1
  elif command -v notify-send >/dev/null 2>&1; then
    notify-send --urgency=critical "Morrow could not start" "$message" >/dev/null 2>&1
  else
    printf '%s\n' "$message" >&2
  fi
}

if [[ ! -f "$ROOT_FILE" ]]; then
  show_error "Morrow's installation record is missing. Reinstall Morrow using install.sh."
  exit 1
fi
ROOT="$(cat -- "$ROOT_FILE")"
APP="$ROOT/.venv/bin/morrow"
if [[ -z "$ROOT" || ! -x "$APP" ]]; then
  printf '[%s] ERROR: Morrow executable is missing: %s\n' "$(date --iso-8601=seconds)" "$APP" >> "$LOG_FILE"
  show_error "Morrow's application files are missing. Reinstall Morrow. Startup log: $LOG_FILE"
  exit 1
fi

{
  printf '\n===== Morrow launch: %s =====\n' "$(date --iso-8601=seconds)"
  printf 'Root: %s\nExecutable: %s\n' "$ROOT" "$APP"
  for name in QT_PLUGIN_PATH QT_QPA_PLATFORM_PLUGIN_PATH QT_QPA_PLATFORMTHEME QML2_IMPORT_PATH QML_IMPORT_PATH PYTHONHOME PYTHONPATH; do
    printf '%s before cleanup: %s\n' "$name" "${!name-<unset>}"
  done
} >> "$LOG_FILE" 2>&1

# PySide6 ships its own Qt plugins. A system-wide Qt path can make it load
# plugins compiled for another Qt build and fail before the first window opens.
unset QT_PLUGIN_PATH QT_QPA_PLATFORM_PLUGIN_PATH QT_QPA_PLATFORMTHEME
unset QML2_IMPORT_PATH QML_IMPORT_PATH PYTHONHOME PYTHONPATH

cd -- "$ROOT" || exit 1
(
  exec "$APP" "$@"
) >> "$LOG_FILE" 2>&1
STATUS=$?
printf '[%s] Morrow exit status: %s\n' "$(date --iso-8601=seconds)" "$STATUS" >> "$LOG_FILE"

if [[ "$STATUS" -ne 0 ]]; then
  show_error "Morrow failed to start (exit code $STATUS). The startup details were saved to: $LOG_FILE"
fi
exit "$STATUS"
