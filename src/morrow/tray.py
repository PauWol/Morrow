from __future__ import annotations

from PySide6.QtCore import QObject
from PySide6.QtGui import QAction, QIcon
from PySide6.QtWidgets import QMenu, QSystemTrayIcon

from .controller import AppController


class TrayIntegration(QObject):
    """KDE-friendly tray controls for an active Morrow session."""

    def __init__(self, controller: AppController, icon: QIcon) -> None:
        super().__init__()
        self.controller = controller
        self.available = QSystemTrayIcon.isSystemTrayAvailable()
        self.tray = QSystemTrayIcon(icon, self)
        self.tray.setToolTip("Morrow")

        self.menu = QMenu()
        self.show_action = QAction("Show Morrow", self)
        self.show_action.triggered.connect(lambda checked=False: controller.showRequested.emit())
        self.menu.addAction(self.show_action)

        self.session_action = QAction("Open current session", self)
        self.session_action.triggered.connect(lambda checked=False: controller.showRequested.emit())
        self.menu.addAction(self.session_action)

        self.menu.addSeparator()
        self.toggle_action = QAction("Pause focus", self)
        self.toggle_action.triggered.connect(lambda checked=False: controller.toggleTimer())
        self.menu.addAction(self.toggle_action)

        self.finish_action = QAction("Finish current block", self)
        self.finish_action.triggered.connect(lambda checked=False: controller.finishCurrentTimer())
        self.menu.addAction(self.finish_action)

        self.menu.addSeparator()
        self.quit_action = QAction("Quit Morrow", self)
        self.quit_action.triggered.connect(lambda checked=False: controller.requestQuit())
        self.menu.addAction(self.quit_action)

        self.tray.setContextMenu(self.menu)
        self.tray.activated.connect(self._on_activated)
        self.controller.timerChanged.connect(self.refresh)
        self.controller.dataChanged.connect(self.refresh)
        self.controller.trayNoticeRequested.connect(self._show_message)
        self.refresh()
        self.tray.setVisible(self.available)

    def _on_activated(self, reason: QSystemTrayIcon.ActivationReason) -> None:
        if reason in (
            QSystemTrayIcon.ActivationReason.Trigger,
            QSystemTrayIcon.ActivationReason.DoubleClick,
        ):
            self.controller.showRequested.emit()

    def _show_message(self, title: str, message: str) -> None:
        if self.available:
            self.tray.showMessage(
                title, message, QSystemTrayIcon.MessageIcon.Information, 5000
            )

    def refresh(self) -> None:
        state = self.controller.timerState
        active = state != "idle"
        remaining = self.controller.remainingSeconds
        minutes, seconds = divmod(remaining, 60)
        state_label = {
            "focus": "Focus",
            "break": "Break",
            "reward": "Reward",
            "idle": "Ready",
        }.get(state, "Ready")
        self.tray.setToolTip(f"Morrow · {state_label} · {minutes:02d}:{seconds:02d}")
        self.session_action.setEnabled(active)
        if state == "break":
            self.toggle_action.setText("Pause break" if self.controller.timerRunning else "Resume break")
            self.finish_action.setText("Skip break")
        elif state == "reward":
            self.toggle_action.setText("Pause reward" if self.controller.timerRunning else "Resume reward")
            self.finish_action.setText("End reward")
        elif state == "focus":
            self.toggle_action.setText("Pause focus" if self.controller.timerRunning else "Resume focus")
            self.finish_action.setText("Finish focus block")
        else:
            self.toggle_action.setText("No active session")
            self.finish_action.setText("Finish current block")
        self.toggle_action.setEnabled(active)
        self.finish_action.setEnabled(active)

    def dispose(self) -> None:
        self.tray.hide()
