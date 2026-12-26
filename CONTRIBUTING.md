# Contributing to Morrow

Thanks for considering a contribution. Morrow is a small, local-first Linux desktop application; contributions should preserve its calm, low-distraction learning experience.

## Before opening an issue

- Search existing issues for duplicates.
- For a bug, include reproduction steps, expected behavior, actual behavior, Linux distribution, desktop environment, Python version and relevant logs.
- Remove usernames, private file paths and other personal information from logs before posting them.
- Keep feature requests focused on a user problem and avoid adding gamification that distracts from learning.

## Development setup

Morrow requires Python 3.11+ and PySide6. From the repository root:

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -e '.[dev]'
```

Alternatively, use `uv`:

```bash
uv venv
uv pip install --python .venv/bin/python -e '.[dev]'
```

## Checks before submitting

```bash
.venv/bin/python -m pytest -q
.venv/bin/ruff check src tests
.venv/bin/python -m build
```

For UI changes, also run Morrow on a Qt desktop session and inspect the affected page at normal and scaled desktop sizes. Static QML contract tests do not prove that the rendered layout is correct.

## Design guidelines

- Preserve the cappuccino palette and typography in `DESIGN.md`.
- Prefer proximity and hierarchy over adding cards, borders or labels.
- Keep focus mode visually quiet. Motion must communicate a state change and should be brief.
- Do not add hover effects to every surface. Popup action buttons have restrained hover feedback; most dashboard controls remain static.
- Keep text readable and preserve keyboard focus and accessible names.
- Do not introduce accounts, telemetry or network dependencies without a clear, documented need.

## Pull requests

- Keep each PR focused and explain the user-visible effect.
- Add or update tests for logic and regressions.
- Update `README.md`, `DESIGN.md` or `CHANGELOG.md` when behavior or setup changes.
- Include before/after screenshots for meaningful UI changes.
- Never commit `.venv`, local databases, logs, build output or personal data.
