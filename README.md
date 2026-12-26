<p align="center">
  <img src="assets/morrow.png" alt="Morrow app icon" width="112" height="112">
</p>

<h1 align="center">Morrow</h1>

<p align="center">
  A calm, local-first Linux app for goal-focused learning — turn focused study into earned leisure time.
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-765744.svg"></a>
  <img alt="Platform: Linux" src="https://img.shields.io/badge/platform-Linux-5D6A53.svg">
  <img alt="Python: 3.11+" src="https://img.shields.io/badge/python-3.11%2B-765744.svg">
  <img alt="Version: 0.1.11" src="https://img.shields.io/badge/version-0.1.11-6D6259.svg">
</p>

<p align="center">
  <img src="docs/screenshots/dashboard.webp" alt="Morrow's cappuccino-themed Today dashboard" width="900">
</p>

Morrow helps you make progress on meaningful learning goals without turning productivity into another noisy game. Plan small tasks, complete focused study blocks, and earn time for activities you choose. Your goals, sessions and reward balance stay on your device.

> **Project status:** early development (0.1.x). Morrow is usable on Linux, with CachyOS and KDE Plasma as the primary target. Expect occasional rough edges and back up your data before testing new builds.

## Features

### Learning plan

- Create learning goals and break them into concrete, finishable tasks.
- Select a task as the next focus target.
- Mark tasks complete and reopen them later. Reopening reverses the task-completion reward bonus; repeated toggling cannot farm extra time.

### Focus sessions and breaks

| Preset    |      Focus | Short break |
| --------- | ---------: | ----------: |
| Classic   | 25 minutes |   5 minutes |
| Deep work | 50 minutes |  10 minutes |
| Steady    | 40 minutes |   8 minutes |

A longer 20-minute break follows every fourth completed focus block. Morrow records elapsed focus time with a monotonic timer so system-clock changes do not distort a session.

### Earned leisure time

- Every 3 minutes of qualifying focused learning earns 1 minute in your reward bank.
- A focus session must last at least 5 minutes to earn leisure time.
- Completing a task adds a 2-minute bonus.
- A learning day requires at least 15 minutes of focus to count toward a streak.
- The 3-day streak milestone awards 15 minutes; the 7-day milestone awards 35 minutes. Each milestone is awarded once per streak.
- Define reward activities such as gaming, reading or watching an episode. Redeem 5, 15 or 30 minutes at a time.
- Unused reward time is returned when a reward session ends early or the app closes.

The reward bank is a personal agreement, not an application blocker. Morrow does not monitor or restrict other applications.

### Progress and desktop integration

- Daily and weekly focus summaries, streaks, completed tasks and recent sessions.
- A persistent active-session summary in the main window.
- KDE system-tray controls for showing Morrow, opening the current session, pausing/resuming, finishing the current block and quitting.
- Closing the main window during an active session hides it to the tray when the desktop provides a system tray.
- Cappuccino-inspired light theme with a deliberately quiet focus interface.
- Keyboard navigation and shortcuts for the five main pages.
- Settings page with a typed-confirmation reset and self-uninstall options.

## Installation

### Quick install (CachyOS / Arch Linux)

Install Morrow with one command:

```bash
curl -fsSL https://raw.githubusercontent.com/PauWol/Morrow/main/install.sh | bash
```

The bootstrap installer downloads the latest source from GitHub into `~/.local/opt/morrow`, creates an isolated Python environment, installs Morrow and registers the KDE application launcher, icon and standalone uninstaller.

> **Review before running:** This command downloads and executes the install script. You can [inspect install.sh first](https://github.com/PauWol/Morrow/blob/main/install.sh).

### Requirements

- Linux desktop. Morrow is primarily developed for CachyOS/Arch Linux and KDE Plasma.
- Python 3.11 or newer.
- `curl` and `git` for the one-line installation.
- Internet access for the initial installation and Python dependencies.

The installer uses [`uv`](https://docs.astral.sh/uv/) when available, otherwise it falls back to Python's built-in `venv` and `pip`.

### Manual installation

If you prefer to manage the checkout yourself:

```bash
git clone https://github.com/PauWol/Morrow.git "$HOME/.local/opt/morrow"
cd "$HOME/.local/opt/morrow"
./install.sh
```

You can also download and extract a source ZIP from the GitHub **Code → Download ZIP** menu, then run `./install.sh` from the extracted project directory. When run from a checkout or source archive, the installer installs that local copy instead of cloning another one.

### Updating

For a Git checkout installed with the quick installer:

```bash
cd "$HOME/.local/opt/morrow"
git pull --ff-only
./install.sh
```

Alternatively, rerun the one-line quick installer. It detects the recorded Git checkout, fast-forwards it from `main`, and reinstalls the app without touching your learning data.

If the checkout contains local changes, the installer stops rather than overwriting them. Commit or stash your changes before updating.

### What the installer does

1. Clones Morrow into `~/.local/opt/morrow`, or updates the existing managed Git checkout.
2. Creates a project-local `.venv` and installs Morrow with PySide6.
3. Installs a stable launcher at `~/.local/bin/morrow-launch`.
4. Installs a standalone uninstaller at `~/.local/bin/morrow-uninstall`.
5. Registers a KDE/XDG desktop entry and the Morrow icon in the user-local hicolor theme.
6. Records the project and data locations so Morrow can update or uninstall itself later.

Launch Morrow from the desktop application menu or run:

```bash
~/.local/bin/morrow-launch
```

### Uninstall

In Morrow, open **Settings → Uninstall Morrow** and follow the typed confirmation. You can choose whether to delete your learning history.

From a terminal, use the standalone helper (it remains available even after the downloaded ZIP or checkout has been deleted):

```bash
# Remove the application and permanently delete Morrow data
~/.local/bin/morrow-uninstall --delete-data

# Remove the application but keep the learning database for a later reinstall
~/.local/bin/morrow-uninstall --keep-data
```

The helper asks for confirmation unless explicitly invoked with `--yes`. No `sudo` is required. You can also run `./uninstall.sh` from the project directory.

## Usage

1. Open **Learning plan** and create a goal, for example `Physics — Mechanics`.
2. Add a task with a clear finish line, such as `Solve three energy problems`.
3. Return to **Today**, select the task and choose a focus preset.
4. Start the session. Pause or resume it as needed; the active session remains accessible from the main window and system tray.
5. When the block ends, take the suggested break. Focus time is added to your reward balance according to the earning rules above.
6. Create a reward activity under **Reward time** and spend the time you have earned.
7. Use **Your progress** to review focus history, weekly rhythm and streaks.

### Keyboard shortcuts

| Shortcut | Action                                                     |
| -------- | ---------------------------------------------------------- |
| `Ctrl+1` | Today                                                      |
| `Ctrl+2` | Learning plan                                              |
| `Ctrl+3` | Reward time                                                |
| `Ctrl+4` | Your progress                                              |
| `Ctrl+5` | Settings                                                   |
| `Esc`    | Dismiss the focus dialog without stopping the active timer |

## Data and privacy

Morrow is local-first. The application does not require an account, telemetry, a hosted service or external API. Runtime learning data is stored locally in SQLite.

| Data                                | Default location                   |
| ----------------------------------- | ---------------------------------- |
| Learning database and reward ledger | `~/.local/share/morrow/`           |
| Configuration and install record    | `~/.config/morrow/`                |
| Cache                               | `~/.cache/morrow/`                 |
| Startup log                         | `~/.local/state/morrow/morrow.log` |
| Launcher and uninstaller            | `~/.local/bin/`                    |

Morrow respects the corresponding XDG environment variables (`XDG_DATA_HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME` and `XDG_STATE_HOME`). Back up the data directory before reinstalling, testing destructive reset actions or changing builds. The **Danger Zone** reset requires typing `RESET`.

## Troubleshooting

### Morrow does not start from the application menu

Start it from a terminal to see the startup log:

```bash
~/.local/bin/morrow-launch
tail -n 120 ~/.local/state/morrow/morrow.log
```

The launcher records Python, Qt and QML startup diagnostics. It also clears inherited Qt plugin, QML import and foreign Python path variables that can conflict with the PySide6 environment.

For verbose Qt plugin diagnostics:

```bash
QT_DEBUG_PLUGINS=1 ~/.local/bin/morrow-launch
```

### The icon or pinned taskbar entry looks outdated

Remove an old pinned Morrow launcher and pin the current **Morrow** entry from the application menu. KDE may need a short moment to refresh its application and icon caches after installation.

### The system tray is unavailable

Tray controls depend on the desktop environment exposing a compatible system tray. Morrow's main-window timer controls remain available even when no tray implementation is present.

When reporting a problem, include your Linux distribution, desktop environment, Python version and the relevant part of `~/.local/state/morrow/morrow.log`. Remove personal information before posting logs publicly.

## Development

### Set up a development environment

Using `uv`:

```bash
uv venv
uv pip install --python .venv/bin/python -e '.[dev]'
```

Using standard Python tooling:

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -e '.[dev]'
```

### Run the application from the checkout

```bash
.venv/bin/python -m morrow
```

Or use the helper script after the environment has been created:

```bash
./run.sh
```

### Run checks

```bash
.venv/bin/python -m pytest -q
.venv/bin/ruff check src tests
.venv/bin/python -m build
```

The test suite covers the SQLite data layer, reward accounting, task completion/reversal, installer behavior and static QML/UI contracts. The GitHub Actions workflow runs tests, lint and package-build checks on supported Python versions. The current CI does not replace a real interactive Qt/KDE desktop smoke test.

## Project structure

```text
morrow/
├── .github/                 # GitHub Actions and issue / PR templates
├── assets/                  # App icon and Linux icon sizes
├── docs/screenshots/        # UI screenshots used in this README
├── packaging/               # Desktop entry, launcher and hicolor theme
├── src/morrow/
│   ├── ui/                  # Qt Quick / QML interface
│   ├── assets/              # Packaged app icons
│   ├── controller.py        # UI-facing application logic
│   ├── launcher.py          # Python startup bootstrap
│   ├── main.py              # Qt application entry point
│   ├── store.py             # SQLite persistence and reward ledger
│   └── tray.py              # System-tray integration
├── tests/                   # Store, installer and UI contract tests
├── install.sh
├── uninstall.sh
└── pyproject.toml
```

## Current limitations and roadmap

Morrow focuses on the planning → focus → reward loop. The current release does **not** yet include flashcards, retrieval-practice quizzes, spaced-repetition scheduling, cloud sync, calendar integration or automatic blocking/monitoring of leisure applications. Those are possible future directions, not current features.

Other current constraints:

- Focus presets and reward conversion values are defaults, not yet exposed as editable settings.
- The reward timer is self-managed and does not enforce restrictions on other applications.
- The system tray depends on desktop-environment support.
- The app is designed for Linux desktops; Windows and macOS are not supported targets.

See [CHANGELOG.md](CHANGELOG.md) for release history and [DESIGN.md](DESIGN.md) for the visual and interaction principles.

## Contributing

Bug reports, usability feedback and pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request. Use the issue templates for reproducible bugs and focused feature requests.

## License

Morrow is distributed under the MIT License. See [LICENSE](LICENSE).
