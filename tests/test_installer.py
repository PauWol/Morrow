from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def test_install_script_installs_standalone_uninstaller(tmp_path: Path):
    fake_bin = tmp_path / "fake-bin"
    fake_bin.mkdir()
    fake_uv = fake_bin / "uv"
    fake_uv.write_text(
        "#!/usr/bin/env bash\n"
        "set -euo pipefail\n"
        "if [[ \"$1\" == \"venv\" ]]; then\n"
        "  mkdir -p .venv/bin\n"
        "  printf '#!/usr/bin/env bash\\nexit 0\\n' > .venv/bin/morrow\n"
        "  chmod +x .venv/bin/morrow\n"
        "fi\n"
    )
    fake_uv.chmod(0o755)

    home = tmp_path / "home with spaces"
    home.mkdir()
    config_home = home / ".config-test"
    data_home = home / ".data-test"
    env = os.environ.copy()
    env.update(
        {
            "HOME": str(home),
            "XDG_CONFIG_HOME": str(config_home),
            "XDG_DATA_HOME": str(data_home),
            "PATH": f"{fake_bin}:{env['PATH']}",
        }
    )
    project = tmp_path / "project with spaces"
    shutil.copytree(
        ROOT,
        project,
        ignore=shutil.ignore_patterns(".venv", ".pytest_cache", "__pycache__", "dist", "build"),
    )
    subprocess.run(
        [str(project / "install.sh")],
        cwd=project,
        env=env,
        check=True,
        capture_output=True,
        text=True,
    )

    helper = home / ".local/bin/morrow-uninstall"
    assert helper.is_file()
    assert os.access(helper, os.X_OK)
    assert Path(config_home / "morrow/install-root").read_text().strip() == str(project)
    assert Path(config_home / "morrow/data-dir").read_text().strip() == str(data_home / "morrow")
    desktop_entry = home / ".local/share/applications/org.morrow.morrow.desktop"
    assert desktop_entry.is_file()
    desktop_text = desktop_entry.read_text()
    assert f'Exec="{str(home)}/.local/bin/morrow-launch"' in desktop_text
    assert "Icon=org.morrow.morrow" in desktop_text
    assert (home / ".local/bin/morrow-launch").is_file()
    assert (home / ".local/share/icons/hicolor/index.theme").is_file()
    assert (home / ".local/share/icons/hicolor/.morrow-created-index-theme").is_file()
    assert (home / ".local/share/icons/hicolor/512x512/apps/org.morrow.morrow.png").is_file()
    assert (home / ".local/share/pixmaps/org.morrow.morrow.png").is_file()
    assert (home / ".local/share/pixmaps/morrow.png").is_file()
    assert (home / ".local/share/icons/hicolor/512x512/apps/morrow.png").is_file()
    result = subprocess.run([str(helper), "--help"], env=env, check=True, capture_output=True, text=True)
    assert "--delete-data" in result.stdout

    # Verify a full in-app-style removal from a self-contained helper after the
    # project has already been installed. This also covers project paths with spaces.
    (data_home / "morrow").mkdir(parents=True)
    (data_home / "morrow/morrow.sqlite3").write_text("test database")
    (home / ".cache/morrow").mkdir(parents=True)
    (config_home / "morrow/preferences.json").write_text("{}")
    subprocess.run(
        [str(helper), "--delete-data", "--yes"],
        env=env,
        check=True,
        capture_output=True,
        text=True,
    )
    assert not project.exists()
    assert not helper.exists()
    assert not (home / ".local/bin/morrow-launch").exists()
    assert not (home / ".local/share/icons/hicolor/index.theme").exists()
    assert not (data_home / "morrow").exists()
    assert not (config_home / "morrow").exists()
    assert not (home / ".cache/morrow").exists()
    assert not desktop_entry.exists()
    assert not (home / ".local/share/icons/hicolor/512x512/apps/org.morrow.morrow.png").exists()
    assert not (home / ".local/share/pixmaps/org.morrow.morrow.png").exists()
    assert not (home / ".local/share/pixmaps/morrow.png").exists()
    assert not (home / ".local/share/icons/hicolor/512x512/apps/morrow.png").exists()


def test_uninstaller_removes_user_local_pixmap_fallback():
    script = (ROOT / "uninstall.sh").read_text()
    assert '"$HOME_DIR/.local/share/pixmaps/${APP_ID}.png"' in script
    assert 'gtk-update-icon-cache -f -t "$ICON_ROOT"' in script


def test_stable_launcher_clears_foreign_qt_paths_and_records_startup(tmp_path: Path):
    home = tmp_path / "home with spaces"
    root = tmp_path / "project with spaces"
    app_dir = root / ".venv/bin"
    app_dir.mkdir(parents=True)
    (home / ".config/morrow").mkdir(parents=True)
    (home / ".config/morrow/install-root").write_text(str(root))
    app = app_dir / "morrow"
    app.write_text(
        "#!/usr/bin/env bash\n"
        "printf 'QT_PLUGIN_PATH=%s\\n' \"${QT_PLUGIN_PATH-<unset>}\"\n"
        "printf 'QT_QPA_PLATFORM_PLUGIN_PATH=%s\\n' \"${QT_QPA_PLATFORM_PLUGIN_PATH-<unset>}\"\n"
        "printf 'QML2_IMPORT_PATH=%s\\n' \"${QML2_IMPORT_PATH-<unset>}\"\n"
    )
    app.chmod(0o755)
    state_home = home / ".local/state"
    env = os.environ.copy()
    env.update(
        {
            "HOME": str(home),
            "XDG_CONFIG_HOME": str(home / ".config"),
            "XDG_STATE_HOME": str(state_home),
            "QT_PLUGIN_PATH": "/foreign/qt/plugins",
            "QT_QPA_PLATFORM_PLUGIN_PATH": "/foreign/qt/platforms",
            "QML2_IMPORT_PATH": "/foreign/qml",
        }
    )
    subprocess.run(
        [str(ROOT / "packaging/morrow-launch.sh")],
        env=env,
        check=True,
        capture_output=True,
        text=True,
    )
    log = (state_home / "morrow/morrow.log").read_text()
    assert "QT_PLUGIN_PATH before cleanup: /foreign/qt/plugins" in log
    assert "QT_PLUGIN_PATH=<unset>" in log
    assert "QT_QPA_PLATFORM_PLUGIN_PATH=<unset>" in log
    assert "QML2_IMPORT_PATH=<unset>" in log
    assert "Morrow exit status: 0" in log


def test_desktop_launches_through_diagnostic_wrapper_and_hicolor_theme():
    desktop = (ROOT / "packaging/org.morrow.morrow.desktop").read_text()
    installer = (ROOT / "packaging/install-desktop-entry.sh").read_text()
    launch_wrapper = (ROOT / "packaging/morrow-launch.sh").read_text()
    assert "Exec=morrow" in desktop
    assert 'LAUNCHER="$HOME/.local/bin/morrow-launch"' in installer
    assert 's|^Exec=morrow$|Exec=' in installer and 'EXEC_PATH_SED' in installer
    assert 's|^Icon=.*$|Icon=${APP_ID}|' in installer
    assert 'packaging/hicolor-index.theme' in installer
    assert 'unset QT_PLUGIN_PATH QT_QPA_PLATFORM_PLUGIN_PATH QT_QPA_PLATFORMTHEME' in launch_wrapper
    assert 'unset QML2_IMPORT_PATH QML_IMPORT_PATH PYTHONHOME PYTHONPATH' in launch_wrapper
    assert 'LOG_FILE="$LOG_DIR/morrow.log"' in launch_wrapper


def _make_fake_uv(fake_bin: Path) -> None:
    fake_bin.mkdir(parents=True, exist_ok=True)
    fake_uv = fake_bin / "uv"
    fake_uv.write_text(
        "#!/usr/bin/env bash\n"
        "set -euo pipefail\n"
        "if [[ \"$1\" == \"venv\" ]]; then\n"
        "  mkdir -p .venv/bin\n"
        "  printf '#!/usr/bin/env bash\\nexit 0\\n' > .venv/bin/morrow\n"
        "  chmod +x .venv/bin/morrow\n"
        "fi\n"
    )
    fake_uv.chmod(0o755)


def test_stdin_installer_bootstraps_and_reuses_managed_checkout(tmp_path: Path):
    git = shutil.which("git")
    if git is None:
        import pytest

        pytest.skip("git is required for the bootstrap installer test")

    remote = tmp_path / "morrow-remote.git"
    source = tmp_path / "morrow-source"
    shutil.copytree(
        ROOT,
        source,
        ignore=shutil.ignore_patterns(
            ".git", ".venv", ".pytest_cache", "__pycache__", "dist", "build"
        ),
    )

    subprocess.run([git, "init", "--bare", str(remote)], check=True, capture_output=True)
    subprocess.run([git, "init", str(source)], check=True, capture_output=True)
    subprocess.run(
        [git, "-C", str(source), "checkout", "-b", "main"],
        check=True,
        capture_output=True,
    )
    subprocess.run([git, "-C", str(source), "config", "user.name", "Morrow Test"], check=True)
    subprocess.run(
        [git, "-C", str(source), "config", "user.email", "morrow-test@example.invalid"],
        check=True,
    )
    subprocess.run([git, "-C", str(source), "add", "-A"], check=True)
    subprocess.run(
        [git, "-C", str(source), "commit", "-m", "test fixture"],
        check=True,
        capture_output=True,
    )
    subprocess.run(
        [git, "-C", str(source), "remote", "add", "origin", str(remote)],
        check=True,
    )
    subprocess.run(
        [git, "-C", str(source), "push", "-u", "origin", "main"],
        check=True,
        capture_output=True,
    )

    home = tmp_path / "home with spaces"
    home.mkdir()
    install_dir = home / ".local/opt/morrow with spaces"
    config_home = home / ".config-morrow"
    data_home = home / ".data-morrow"
    fake_bin = tmp_path / "fake-bin"
    _make_fake_uv(fake_bin)

    env = os.environ.copy()
    env.update(
        {
            "HOME": str(home),
            "XDG_CONFIG_HOME": str(config_home),
            "XDG_DATA_HOME": str(data_home),
            "MORROW_REPOSITORY_URL": remote.as_uri(),
            "MORROW_INSTALL_DIR": str(install_dir),
            "PATH": f"{fake_bin}:{env['PATH']}",
        }
    )
    bootstrap_script = (ROOT / "install.sh").read_text()

    # No script filename means Bash received the installer on stdin (curl | bash).
    subprocess.run(
        ["bash"],
        input=bootstrap_script,
        cwd=home,
        env=env,
        check=True,
        capture_output=True,
        text=True,
    )

    assert (install_dir / ".git").is_dir()
    assert Path(config_home / "morrow/install-root").read_text().strip() == str(install_dir)
    assert (home / ".local/bin/morrow-uninstall").is_file()
    assert (home / ".local/bin/morrow-launch").is_file()
    assert (home / ".local/share/applications/org.morrow.morrow.desktop").is_file()

    # Publish a new commit and run the same stdin installer again. It should
    # fast-forward the managed checkout rather than cloning a second copy.
    (source / "bootstrap-update-marker.txt").write_text("updated\n")
    subprocess.run([git, "-C", str(source), "add", "bootstrap-update-marker.txt"], check=True)
    subprocess.run(
        [git, "-C", str(source), "commit", "-m", "test bootstrap update"],
        check=True,
        capture_output=True,
    )
    subprocess.run(
        [git, "-C", str(source), "push", "origin", "main"],
        check=True,
        capture_output=True,
    )
    subprocess.run(
        ["bash"],
        input=bootstrap_script,
        cwd=home,
        env=env,
        check=True,
        capture_output=True,
        text=True,
    )
    assert (install_dir / "bootstrap-update-marker.txt").read_text() == "updated\n"
    assert Path(config_home / "morrow/install-root").read_text().strip() == str(install_dir)
