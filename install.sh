#!/usr/bin/env bash
set -euo pipefail

# Morrow installer
# - Running ./install.sh from a checkout/archive installs that source tree.
# - Running the script downloaded from GitHub (curl | bash) bootstraps a checkout
#   into ~/.local/opt/morrow, then runs the exact same local installation path.

REPOSITORY_URL="${MORROW_REPOSITORY_URL:-https://github.com/PauWol/Morrow.git}"
BRANCH="${MORROW_BRANCH:-main}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
APP_CONFIG_DIR="$CONFIG_HOME/morrow"
INSTALL_RECORD="$APP_CONFIG_DIR/install-root"
DEFAULT_INSTALL_DIR="${MORROW_INSTALL_DIR:-$HOME/.local/opt/morrow}"
ROOT=""

log() {
  printf '[Morrow] %s\n' "$*"
}

fail() {
  printf '[Morrow] ERROR: %s\n' "$*" >&2
  exit 1
}

is_morrow_checkout() {
  local candidate="$1"
  [[ -f "$candidate/pyproject.toml" && -d "$candidate/src/morrow" && -f "$candidate/uninstall.sh" ]]
}

is_expected_remote() {
  local candidate="$1"
  local remote
  remote="$(git -C "$candidate" remote get-url origin 2>/dev/null || true)"
  [[ "$remote" == "$REPOSITORY_URL" || \
     "$remote" == "https://github.com/PauWol/Morrow.git" || \
     "$remote" == "https://github.com/PauWol/Morrow" || \
     "$remote" == "git@github.com:PauWol/Morrow.git" || \
     "$remote" == "ssh://git@github.com/PauWol/Morrow.git" ]]
}

# A real script path means this is a manual install from a checkout or archive.
# When invoked from stdin (curl | bash), BASH_SOURCE[0] is empty or not a project
# file, so bootstrap the repository before continuing.
SCRIPT_SOURCE="${BASH_SOURCE[0]:-}"
if [[ -n "$SCRIPT_SOURCE" && -f "$SCRIPT_SOURCE" ]]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "$SCRIPT_SOURCE")" && pwd -P)"
  if is_morrow_checkout "$SCRIPT_DIR"; then
    ROOT="$SCRIPT_DIR"
  fi
fi

if [[ -z "$ROOT" ]]; then
  command -v git >/dev/null 2>&1 || fail "Git is required for the one-line installer. Install it with: sudo pacman -S git"
  command -v python3 >/dev/null 2>&1 || fail "Python 3 is required. Install Python 3.11 or newer first."

  # Reuse a previous Git checkout when the install record points to this repo.
  # Older ZIP-based installs are deliberately left untouched; the bootstrap
  # creates a managed Git checkout beside them instead of deleting user files.
  if [[ -z "${MORROW_INSTALL_DIR:-}" && -f "$INSTALL_RECORD" ]]; then
    RECORDED_ROOT="$(<"$INSTALL_RECORD")"
    if [[ -n "$RECORDED_ROOT" && -d "$RECORDED_ROOT/.git" ]] && is_expected_remote "$RECORDED_ROOT"; then
      ROOT="$RECORDED_ROOT"
    fi
  fi

  if [[ -z "$ROOT" ]]; then
    ROOT="$DEFAULT_INSTALL_DIR"
    if [[ -e "$ROOT" && ! -d "$ROOT/.git" ]]; then
      fail "The install directory already exists but is not a Git checkout: $ROOT\nMove it aside or choose another path with MORROW_INSTALL_DIR=/path."
    fi

    if [[ -d "$ROOT/.git" ]]; then
      is_expected_remote "$ROOT" || fail "The existing checkout has a different Git remote: $ROOT\nChoose another path with MORROW_INSTALL_DIR=/path."
      if [[ -n "$(git -C "$ROOT" status --porcelain)" ]]; then
        fail "The existing checkout has local changes: $ROOT\nCommit or stash them before updating Morrow."
      fi
      log "Updating existing checkout in $ROOT"
      git -C "$ROOT" fetch --prune origin "$BRANCH"
      git -C "$ROOT" merge --ff-only FETCH_HEAD
    else
      mkdir -p "$(dirname -- "$ROOT")"
      STAGING_DIR="${ROOT}.bootstrap.$$"
      [[ ! -e "$STAGING_DIR" ]] || fail "Temporary bootstrap path already exists: $STAGING_DIR"
      cleanup() {
        [[ -z "${STAGING_DIR:-}" || ! -d "$STAGING_DIR" ]] || rm -rf -- "$STAGING_DIR"
      }
      trap cleanup EXIT
      log "Downloading Morrow from GitHub"
      git clone --branch "$BRANCH" --depth 1 "$REPOSITORY_URL" "$STAGING_DIR"
      is_morrow_checkout "$STAGING_DIR" || fail "The downloaded repository is missing required Morrow files."
      mv -- "$STAGING_DIR" "$ROOT"
      STAGING_DIR=""
      trap - EXIT
    fi
  fi

  is_morrow_checkout "$ROOT" || fail "Morrow source files were not found in: $ROOT"
  log "Source ready. Continuing with the standard installer."
  exec bash "$ROOT/install.sh"
fi

ROOT="$(cd -- "$ROOT" && pwd -P)"
cd -- "$ROOT"

# Validate the Python runtime before creating the virtual environment.
PYTHON_BIN="${MORROW_PYTHON:-python3}"
command -v "$PYTHON_BIN" >/dev/null 2>&1 || fail "Could not find $PYTHON_BIN. Install Python 3.11 or newer."
PYTHON_VERSION="$("$PYTHON_BIN" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
if ! "$PYTHON_BIN" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)'; then
  fail "Morrow requires Python 3.11 or newer; found $PYTHON_VERSION. Set MORROW_PYTHON=/path/to/python3.11 to choose another interpreter."
fi

log "Installing Morrow from $ROOT"
if command -v uv >/dev/null 2>&1; then
  uv venv --python "$PYTHON_BIN" .venv
  uv pip install --python .venv/bin/python -e .
else
  "$PYTHON_BIN" -m venv .venv
  .venv/bin/python -m pip install --upgrade pip
  .venv/bin/python -m pip install -e .
fi

# Keep an independent uninstaller outside the project directory so Morrow can
# remove itself later even after the downloaded archive or checkout is deleted.
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
BIN_DIR="$HOME/.local/bin"
mkdir -p "$APP_CONFIG_DIR" "$BIN_DIR"
printf '%s\n' "$ROOT" > "$INSTALL_RECORD"
printf '%s\n' "$DATA_HOME/morrow" > "$APP_CONFIG_DIR/data-dir"
install -m 0755 "$ROOT/uninstall.sh" "$BIN_DIR/morrow-uninstall"
install -m 0755 "$ROOT/packaging/morrow-launch.sh" "$BIN_DIR/morrow-launch"

"$ROOT/packaging/install-desktop-entry.sh"

printf '\n'
log "Installation complete."
printf '  Open Morrow from your desktop application menu, or run:\n  %s/morrow-launch\n' "$BIN_DIR"
printf '  Startup log: %s/morrow/morrow.log\n' "${XDG_STATE_HOME:-$HOME/.local/state}"
printf '  Uninstall later: %s/morrow-uninstall\n' "$BIN_DIR"
