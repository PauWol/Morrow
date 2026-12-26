from __future__ import annotations

import logging
import os
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QCoreApplication, QTimer, QUrl, qInstallMessageHandler
from PySide6.QtGui import QIcon
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuickControls2 import QQuickStyle
from PySide6.QtWidgets import QApplication

from .controller import AppController
from .tray import TrayIntegration


def _qt_message_handler(mode, context, message: str) -> None:
    """Preserve Qt/QML diagnostics when the app is launched from the menu."""
    level = getattr(mode, "name", str(mode))
    source_file = getattr(context, "file", None) if context is not None else None
    source_line = getattr(context, "line", None) if context is not None else None
    source = f" ({source_file}:{source_line})" if source_file else ""
    logging.getLogger("morrow.qt").warning("%s: %s%s", level, message, source)


def main() -> int:
    qInstallMessageHandler(_qt_message_handler)
    QCoreApplication.setOrganizationName("Morrow")
    QCoreApplication.setOrganizationDomain("morrow.local")
    QCoreApplication.setApplicationName("Morrow")
    QQuickStyle.setStyle("Basic")
    logging.getLogger("morrow").info("Starting Morrow %s", __import__("morrow").__version__)

    app = QApplication(sys.argv)
    app.setApplicationDisplayName("Morrow")
    # On KDE Wayland, this must exactly match the installed .desktop basename.
    app.setDesktopFileName("org.morrow.morrow")
    app.setQuitOnLastWindowClosed(False)

    package_dir = Path(__file__).parent
    icon_path = package_dir / "assets" / "morrow.png"
    if not icon_path.exists():
        icon_path = package_dir.parent.parent / "assets" / "morrow.png"
    icon = QIcon(str(icon_path))
    app.setWindowIcon(icon)

    controller = AppController()
    tray = TrayIntegration(controller, icon)
    controller.setTrayAvailable(tray.available)
    controller.quitRequested.connect(app.quit)

    def launch_uninstaller(delete_data: bool) -> None:
        helper = Path.home() / ".local" / "bin" / "morrow-uninstall"
        data_option = "--delete-data" if delete_data else "--keep-data"
        try:
            subprocess.Popen(
                [str(helper), data_option, "--yes", "--wait-pid", str(os.getpid())],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                close_fds=True,
                start_new_session=True,
            )
        except OSError as exc:
            controller.reportUninstallError(str(exc))
            return
        # Let the QML dialog close cleanly, then shutdown() records/refunds any timer.
        QTimer.singleShot(150, app.quit)

    controller.uninstallRequested.connect(launch_uninstaller)

    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("app", controller)
    # Explicit import path makes sibling QML components available in both
    # editable installs and regular wheels.
    engine.addImportPath(str(package_dir / "ui"))
    qml_path = package_dir / "ui" / "Main.qml"
    logging.getLogger("morrow").info("Loading QML interface from %s", qml_path)
    try:
        engine.load(QUrl.fromLocalFile(str(qml_path)))
    except BaseException:
        logging.getLogger("morrow").exception("QML engine raised while loading %s", qml_path)
        tray.dispose()
        controller.store.close()
        raise
    if not engine.rootObjects():
        logging.getLogger("morrow").error(
            "QML engine created no root window from %s. Check preceding Qt/QML errors in the startup log.",
            qml_path,
        )
        tray.dispose()
        controller.store.close()
        return 1

    window = engine.rootObjects()[0]
    # On KDE Wayland the desktop entry is the authoritative taskbar icon source.
    window.setIcon(icon)

    def show_window() -> None:
        window.show()
        window.raise_()
        window.requestActivate()

    controller.showRequested.connect(show_window)
    app.aboutToQuit.connect(controller.shutdown)
    app.aboutToQuit.connect(tray.dispose)
    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
