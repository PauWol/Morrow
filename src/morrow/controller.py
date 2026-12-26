from __future__ import annotations

import os
import sqlite3
import time
from pathlib import Path
from typing import Any

from PySide6.QtCore import Property, QObject, QSettings, QTimer, Signal, Slot

from .audio import AudioCuePlayer, due_timer_cues
from .store import Store, local_iso


class AppController(QObject):
    dataChanged = Signal()
    timerChanged = Signal()
    messageChanged = Signal()
    showRequested = Signal()
    quitRequested = Signal()
    trayNoticeRequested = Signal(str, str)
    trayAvailabilityChanged = Signal()
    uninstallRequested = Signal(bool)
    settingsChanged = Signal()

    def __init__(self, store: Store | None = None) -> None:
        super().__init__()
        self.store = store or Store()
        self._selected_task_id = -1
        self._focus_duration = 25 * 60
        self._short_break_duration = 5 * 60
        self._long_break_duration = 20 * 60
        self._timer_state = "idle"  # idle, focus, break, reward
        self._timer_running = False
        self._timer_duration = self._focus_duration
        self._timer_elapsed = 0.0
        self._resume_started = 0.0
        self._session_started_at = ""
        self._remaining = self._focus_duration
        self._reward_category_id = -1
        self._reward_category_name = ""
        self._last_message = ""
        self._tray_available = False
        self._settings = QSettings()
        self._audio_reminders_enabled = self._settings.value(
            "audio/remindersEnabled", True, type=bool
        )
        self._audio_player = AudioCuePlayer(self)
        self._last_tick_remaining = self._timer_duration
        self._timer = QTimer(self)
        self._timer.setInterval(1000)
        self._timer.timeout.connect(self._tick)
        self.refresh()

    # Exposed state -------------------------------------------------------
    @Property("QVariantList", notify=dataChanged)
    def goals(self) -> list[dict[str, Any]]:
        return self.store.list_goals()

    @Property("QVariantList", notify=dataChanged)
    def tasks(self) -> list[dict[str, Any]]:
        return self.store.list_tasks(include_completed=True)

    @Property("QVariantList", notify=dataChanged)
    def openTasks(self) -> list[dict[str, Any]]:
        return self.store.list_tasks(include_completed=False)

    @Property("QVariantList", notify=dataChanged)
    def rewardCategories(self) -> list[dict[str, Any]]:
        return self.store.list_reward_categories()

    @Property("QVariantMap", notify=dataChanged)
    def stats(self) -> dict[str, Any]:
        return self.store.statistics()

    @Property("QVariantList", notify=dataChanged)
    def recentSessions(self) -> list[dict[str, Any]]:
        return self.store.recent_sessions()

    @Property(int, notify=dataChanged)
    def selectedTaskId(self) -> int:
        return self._selected_task_id

    @Property(str, notify=dataChanged)
    def selectedTaskTitle(self) -> str:
        task = self._find_task(self._selected_task_id)
        return task["title"] if task else "Choose a task"

    @Property(str, notify=dataChanged)
    def selectedGoalTitle(self) -> str:
        task = self._find_task(self._selected_task_id)
        return task["goalTitle"] if task else "No learning goal selected"

    @Property(int, notify=timerChanged)
    def remainingSeconds(self) -> int:
        if self._timer_running:
            elapsed = self._timer_elapsed + (time.monotonic() - self._resume_started)
            return max(0, int(self._timer_duration - elapsed + 0.999))
        return max(0, int(self._remaining + 0.999))

    @Property(int, notify=timerChanged)
    def timerDurationSeconds(self) -> int:
        return self._timer_duration

    @Property(str, notify=timerChanged)
    def timerState(self) -> str:
        return self._timer_state

    @Property(bool, notify=timerChanged)
    def timerRunning(self) -> bool:
        return self._timer_running

    @Property(str, notify=timerChanged)
    def timerLabel(self) -> str:
        if self._timer_state == "focus":
            return "FOCUS SESSION"
        if self._timer_state == "break":
            return "TAKE A BREATH"
        if self._timer_state == "reward":
            return "YOUR REWARD TIME"
        return "READY WHEN YOU ARE"

    @Property(str, notify=timerChanged)
    def sessionTitle(self) -> str:
        if self._timer_state == "break":
            return "A moment to reset."
        if self._timer_state == "reward":
            return self._reward_category_name
        return self.selectedTaskTitle

    @Property(str, notify=timerChanged)
    def sessionSubtitle(self) -> str:
        if self._timer_state == "break":
            return "Step away from the screen, stretch, or get some water."
        if self._timer_state == "reward":
            return "This is time you earned. Enjoy it without rushing."
        return self.selectedGoalTitle

    @Property(str, notify=messageChanged)
    def lastMessage(self) -> str:
        return self._last_message

    @Property(bool, notify=trayAvailabilityChanged)
    def trayAvailable(self) -> bool:
        return self._tray_available

    @Property(bool, notify=settingsChanged)
    def audioRemindersEnabled(self) -> bool:
        return self._audio_reminders_enabled

    @Slot(bool)
    def setAudioRemindersEnabled(self, enabled: bool) -> None:
        enabled = bool(enabled)
        if self._audio_reminders_enabled == enabled:
            return
        self._audio_reminders_enabled = enabled
        if not enabled:
            self._audio_player.cancel_pending()
        self._settings.setValue("audio/remindersEnabled", enabled)
        self.settingsChanged.emit()

    @Property(bool, constant=True)
    def uninstallAvailable(self) -> bool:
        helper = Path.home() / ".local" / "bin" / "morrow-uninstall"
        return helper.is_file() and os.access(helper, os.X_OK)

    @Property(str, constant=True)
    def uninstallCommand(self) -> str:
        return "~/.local/bin/morrow-uninstall"

    # Refresh and selection ----------------------------------------------
    @Slot()
    def refresh(self) -> None:
        open_tasks = self.store.list_tasks()
        if self._selected_task_id < 0 or not any(
            task["id"] == self._selected_task_id for task in open_tasks
        ):
            self._selected_task_id = open_tasks[0]["id"] if open_tasks else -1
        self.dataChanged.emit()
        self.timerChanged.emit()

    def _find_task(self, task_id: int) -> dict[str, Any] | None:
        return next((task for task in self.store.list_tasks(True) if task["id"] == task_id), None)

    @Slot(int)
    def selectTask(self, task_id: int) -> None:
        if self._timer_running or self._timer_state != "idle":
            return
        self._selected_task_id = int(task_id)
        self.dataChanged.emit()

    @Slot(int)
    def setFocusPreset(self, preset_index: int) -> None:
        if self._timer_state != "idle" or self._timer_running:
            return
        presets = {0: (25, 5), 1: (50, 10), 2: (40, 8)}
        focus_minutes, break_minutes = presets.get(preset_index, (25, 5))
        self._focus_duration = focus_minutes * 60
        self._short_break_duration = break_minutes * 60
        self._remaining = self._focus_duration
        self._timer_duration = self._focus_duration
        self.timerChanged.emit()

    # Timer ---------------------------------------------------------------
    @Slot()
    def startFocus(self) -> None:
        if self._timer_state == "reward" or self._timer_state == "focus":
            return
        if self._selected_task_id < 0:
            self._set_message("Add a learning task before starting a focus session.")
            return
        if self._timer_state == "break":
            self.skipBreak()
        self._timer_state = "focus"
        self._timer_duration = self._focus_duration
        self._timer_elapsed = 0.0
        self._remaining = self._timer_duration
        self._last_tick_remaining = self._timer_duration
        self._session_started_at = local_iso()
        self._resume_started = time.monotonic()
        self._timer_running = True
        self._timer.start()
        self.timerChanged.emit()

    @Slot(int, int)
    def startReward(self, category_id: int, minutes: int) -> None:
        if self._timer_state != "idle" or self._timer_running:
            self._set_message("Finish the current timer before starting reward time.")
            return
        ok, message = self.store.redeem_reward(category_id, minutes)
        if not ok:
            self._set_message(message)
            return
        category = next(
            (item for item in self.store.list_reward_categories() if item["id"] == category_id),
            None,
        )
        self._reward_category_id = category_id
        self._reward_category_name = category["name"] if category else "Reward time"
        self._timer_state = "reward"
        self._timer_duration = max(1, minutes) * 60
        self._timer_elapsed = 0.0
        self._remaining = self._timer_duration
        self._last_tick_remaining = self._timer_duration
        self._resume_started = time.monotonic()
        self._timer_running = True
        self._timer.start()
        self._set_message(f"{minutes} minutes reserved for {self._reward_category_name}.")
        self.dataChanged.emit()
        self.timerChanged.emit()

    @Slot()
    def finishReward(self) -> None:
        if self._timer_state != "reward":
            return
        unused_seconds = self.remainingSeconds
        self._timer.stop()
        self._timer_running = False
        self.store.refund_reward(self._reward_category_id, unused_seconds)
        used_seconds = max(0, self._timer_duration - unused_seconds)
        self._timer_state = "idle"
        self._timer_duration = self._focus_duration
        self._timer_elapsed = 0.0
        self._remaining = self._focus_duration
        self._reward_category_id = -1
        self._reward_category_name = ""
        self.refresh()
        self._set_message(
            f"Reward session ended · {self._format_duration(used_seconds)} used, "
            f"{self._format_duration(unused_seconds)} returned to your bank."
        )

    @Slot()
    def toggleTimer(self) -> None:
        if self._timer_state == "idle":
            return
        if self._timer_running:
            self.pauseTimer()
        else:
            self.resumeTimer()

    @Slot()
    def finishCurrentTimer(self) -> None:
        if self._timer_state == "focus":
            self.finishFocus()
        elif self._timer_state == "break":
            self.skipBreak()
        elif self._timer_state == "reward":
            self.finishReward()

    @Slot(bool)
    def setTrayAvailable(self, available: bool) -> None:
        available = bool(available)
        if self._tray_available == available:
            return
        self._tray_available = available
        self.trayAvailabilityChanged.emit()

    @Slot()
    def notifyHiddenToTray(self) -> None:
        self.trayNoticeRequested.emit(
            "Morrow is still running",
            "Your session continues. Open Morrow from the system tray to return to it.",
        )

    @Slot()
    def requestQuit(self) -> None:
        self.quitRequested.emit()

    @Slot(bool)
    def requestUninstall(self, delete_data: bool) -> None:
        helper = Path.home() / ".local" / "bin" / "morrow-uninstall"
        if not helper.is_file() or not os.access(helper, os.X_OK):
            self._set_message(
                "The uninstall helper is missing. Run ./uninstall.sh from the Morrow project folder."
            )
            return
        self.uninstallRequested.emit(bool(delete_data))

    @Slot(str)
    def reportUninstallError(self, message: str) -> None:
        self._set_message(f"Could not start the uninstaller: {message}")

    @Slot()
    def resetAll(self) -> None:
        self._timer.stop()
        self._timer_running = False
        self._timer_state = "idle"
        self._focus_duration = 25 * 60
        self._short_break_duration = 5 * 60
        self._long_break_duration = 20 * 60
        self._timer_duration = self._focus_duration
        self._timer_elapsed = 0.0
        self._remaining = self._focus_duration
        self._last_tick_remaining = self._focus_duration
        self._session_started_at = ""
        self._reward_category_id = -1
        self._reward_category_name = ""
        self._selected_task_id = -1
        self.store.clear_all()
        self.refresh()
        self._set_message("Morrow has been reset. Your local history and reward balance are empty.")

    @Slot()
    def pauseTimer(self) -> None:
        if not self._timer_running:
            return
        self._timer_elapsed += time.monotonic() - self._resume_started
        self._remaining = max(0.0, self._timer_duration - self._timer_elapsed)
        self._timer_running = False
        self._timer.stop()
        self.timerChanged.emit()

    @Slot()
    def resumeTimer(self) -> None:
        if self._timer_running or self._timer_state == "idle":
            return
        if self._remaining <= 0:
            return
        self._resume_started = time.monotonic()
        self._timer_running = True
        self._timer.start()
        self.timerChanged.emit()

    @Slot()
    def finishFocus(self) -> None:
        if self._timer_state != "focus":
            return
        elapsed = self._current_elapsed()
        self._timer.stop()
        self._timer_running = False
        self._save_focus(elapsed, completed_block=False)
        self._begin_break()

    @Slot()
    def startBreak(self) -> None:
        if self._timer_state == "break" and not self._timer_running:
            self.resumeTimer()

    @Slot()
    def skipBreak(self) -> None:
        self._timer.stop()
        self._timer_running = False
        self._timer_state = "idle"
        self._timer_duration = self._focus_duration
        self._remaining = self._focus_duration
        self._timer_elapsed = 0.0
        self.timerChanged.emit()

    def _current_elapsed(self) -> int:
        elapsed = self._timer_elapsed
        if self._timer_running:
            elapsed += time.monotonic() - self._resume_started
        return max(0, int(elapsed))

    def _play_audio_cue(self, cue_name: str) -> None:
        if self._audio_reminders_enabled:
            self._audio_player.play(cue_name)

    def _tick(self) -> None:
        remaining = self.remainingSeconds
        for cue_name in due_timer_cues(
            self._timer_state, self._last_tick_remaining, remaining
        ):
            self._play_audio_cue(cue_name)
        self._last_tick_remaining = remaining

        if remaining <= 0:
            self._timer.stop()
            self._timer_running = False
            if self._timer_state == "focus":
                self._play_audio_cue("focus_complete")
                elapsed = self._timer_duration
                self._save_focus(elapsed, completed_block=True)
                self._begin_break()
            elif self._timer_state == "break":
                self._play_audio_cue("break_complete")
                self._timer_state = "idle"
                self._timer_duration = self._focus_duration
                self._remaining = self._focus_duration
                self._timer_elapsed = 0.0
                self._set_message("Break complete. Return when you feel ready.")
            elif self._timer_state == "reward":
                self._play_audio_cue("focus_complete")
                self._timer_state = "idle"
                self._timer_duration = self._focus_duration
                self._remaining = self._focus_duration
                self._timer_elapsed = 0.0
                self._reward_category_id = -1
                self._reward_category_name = ""
                self.dataChanged.emit()
                self._set_message("Your reward time is up. Back to your day.")
        self.timerChanged.emit()

    def _save_focus(self, elapsed: int, completed_block: bool) -> None:
        if elapsed <= 0:
            self._set_message("No study time was recorded for that session.")
            return
        result = self.store.record_focus_session(
            task_id=self._selected_task_id if self._selected_task_id > 0 else None,
            duration_seconds=elapsed,
            started_at=self._session_started_at or local_iso(),
            ended_at=local_iso(),
            completed_block=completed_block,
            reward_ratio=3,
        )
        earned = result["totalEarned"]
        minutes = elapsed // 60
        if earned:
            self._set_message(
                f"{minutes} minutes studied · {self._format_duration(earned)} added to your reward bank."
            )
        else:
            self._set_message(
                f"{minutes} minutes studied. Sessions of at least 5 minutes earn leisure time."
            )
        if result["streakBonusSeconds"]:
            self._set_message(
                self._last_message
                + f" A learning streak milestone added {self._format_duration(result['streakBonusSeconds'])}."
            )
        self._timer_state = "idle"
        self._timer_duration = self._focus_duration
        self._timer_elapsed = 0.0
        self._remaining = self._focus_duration
        # Refresh the dashboard without emitting timerChanged: _begin_break() may
        # immediately transition the same modal from focus to break.
        self.dataChanged.emit()

    def _begin_break(self) -> None:
        today_sessions = self.store.connection.execute(
            "SELECT COUNT(*) FROM focus_sessions WHERE substr(ended_at, 1, 10) = ?",
            (local_iso()[:10],),
        ).fetchone()[0]
        duration = self._long_break_duration if today_sessions % 4 == 0 else self._short_break_duration
        self._timer_state = "break"
        self._timer_duration = duration
        self._timer_elapsed = 0.0
        self._remaining = duration
        self._last_tick_remaining = duration
        self._resume_started = time.monotonic()
        self._timer_running = True
        self._timer.start()
        self.timerChanged.emit()

    # Goal and task actions ----------------------------------------------
    @Slot(str, str)
    def createGoal(self, title: str, description: str) -> None:
        if not title.strip():
            self._set_message("Give your learning goal a name first.")
            return
        self.store.create_goal(title, description)
        self.refresh()
        self._set_message(f"Learning goal created: {title.strip()}")

    @Slot(int, str, str, int)
    def createTask(self, goal_id: int, title: str, description: str, estimated_minutes: int) -> None:
        if not title.strip():
            self._set_message("Give the task a clear outcome.")
            return
        if goal_id <= 0:
            self._set_message("Create a learning goal before adding a task.")
            return
        task_id = self.store.create_task(goal_id, title, description, estimated_minutes)
        self._selected_task_id = task_id
        self.refresh()
        self._set_message("Task added to your learning plan.")

    @Slot(int, bool)
    def setTaskCompleted(self, task_id: int, completed: bool) -> None:
        changed, _ = self.store.set_task_completed(task_id, completed)
        if not changed:
            self._set_message("That task is already in this state.")
            return
        self.refresh()
        if completed:
            self._set_message("Task completed · 2 minutes added to your reward bank.")
        else:
            self._set_message(
                "Task reopened · the 2-minute completion bonus was reversed. "
                "If it was already spent, future focus rewards first cover it."
            )

    @Slot(int)
    def completeTask(self, task_id: int) -> None:
        self.setTaskCompleted(task_id, True)

    @Slot(int)
    def deleteTask(self, task_id: int) -> None:
        self.store.delete_task(task_id)
        self.refresh()
        self._set_message("Task removed.")

    @Slot(int)
    def deleteGoal(self, goal_id: int) -> None:
        self.store.delete_goal(goal_id)
        self.refresh()
        self._set_message("Learning goal removed.")

    # Reward actions ------------------------------------------------------
    @Slot(str)
    def createRewardCategory(self, name: str) -> None:
        if not name.strip():
            self._set_message("Give your reward a name.")
            return
        try:
            self.store.create_reward_category(name)
        except sqlite3.IntegrityError as exc:
            self._set_message(f"Could not add that reward: {exc}")
            return
        self.refresh()
        self._set_message(f"Reward added: {name.strip()}")

    # Utilities ----------------------------------------------------------
    @Slot()
    def clearMessage(self) -> None:
        self._last_message = ""
        self.messageChanged.emit()

    def _set_message(self, message: str) -> None:
        self._last_message = message
        self.messageChanged.emit()

    @staticmethod
    def _format_duration(seconds: int) -> str:
        minutes, remaining = divmod(max(0, seconds), 60)
        if remaining:
            return f"{minutes}m {remaining:02d}s"
        return f"{minutes} min"

    @Slot()
    def shutdown(self) -> None:
        if self._timer_state == "focus":
            # Keep partial work, including a paused block, rather than silently losing it.
            elapsed = self._current_elapsed()
            self._timer.stop()
            self._timer_running = False
            if elapsed >= 60:
                self._save_focus(elapsed, completed_block=False)
        elif self._timer_state == "reward":
            # Unused reserved time is returned when the app closes, including while paused.
            unused_seconds = self.remainingSeconds
            self._timer.stop()
            self._timer_running = False
            self.store.refund_reward(self._reward_category_id, unused_seconds)
        self.store.close()
